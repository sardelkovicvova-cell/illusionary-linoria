local InputService = game:GetService('UserInputService');
local TextService = game:GetService('TextService');
local CoreGui = game:GetService('CoreGui');
local Teams = game:GetService('Teams');
local Players = game:GetService('Players');
local RunService = game:GetService('RunService')
local TweenService = game:GetService('TweenService');
local Lighting = game:GetService('Lighting');
local RenderStepped = RunService.RenderStepped;
local LocalPlayer = Players.LocalPlayer;
local Mouse = LocalPlayer:GetMouse();

local ProtectGui = protectgui
if not ProtectGui and syn and syn.protect_gui then
    ProtectGui = syn.protect_gui
end
if not ProtectGui then
    ProtectGui = function() end
end

local ScreenGui = Instance.new('ScreenGui');
ProtectGui(ScreenGui);
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Global;
ScreenGui.Parent = CoreGui;

local Toggles = {};
local Options = {};

getgenv().Toggles = Toggles;
getgenv().Options = Options;

local Library = {
    Registry = {},
    RegistryMap = {},
    HudRegistry = {},

    FontColor = Color3.fromRGB(255, 255, 255),
    MainColor = Color3.fromRGB(28, 28, 28),
    BackgroundColor = Color3.fromRGB(20, 20, 20),
    AccentColor = Color3.fromRGB(0, 85, 255),
    OutlineColor = Color3.fromRGB(50, 50, 50),
    RiskColor = Color3.fromRGB(255, 50, 50),

    Black = Color3.new(0, 0, 0),

    Font = Enum.Font.Code,
    FontSize = 14,

    OpenedFrames = {},
    DependencyBoxes = {},

    Signals = {},
    ScreenGui = ScreenGui,

    Toggled = false,
    MenuGlowEnabled = true,
    MenuGlowThickness = 2,
    MenuGlowTransparency = 0.35,
    TabTransitionTime = 0.18,
    WireframeDrag = true,
    UseBlur = false,
    BlurSize = 15,

    KeybindMode = 'All',

    NotifyConfig = {
        Alignment = 'Left',
        BarSide = 'Left',
        PosXScale = 0,
        PosYScale = 0.05,
        Transparency = 0,
        Font = nil,
        FontSize = nil,
        TextColor = nil,
        MaxWidth = 320,
        Duration = 5,
    },

    KeybindConfig = {
        BackgroundColor = Color3.fromRGB(45, 45, 45),
        TextColor = Color3.fromRGB(235, 235, 235),
        HeaderColor = Color3.fromRGB(255, 255, 255),
        Font = Enum.Font.Gotham,
        FontSize = 12,
        HeaderFontSize = 17,
        Transparency = 0,
        Visible = true,
        Position = UDim2.new(0, 10, 0.5, 0),
        Width = 210,
    },

    _NotifySideFlip = false,
}

Library.KeyPickerList = {};

Library.BlurEffect = Instance.new("BlurEffect")
Library.BlurEffect.Name = "LinoriaBlur"
Library.BlurEffect.Size = 0
Library.BlurEffect.Enabled = false
pcall(function() Library.BlurEffect.Parent = Lighting end)

function Library:UpdateBlur()
    if Library.UseBlur then
        if Library.Toggled then
            Library.BlurEffect.Enabled = true
            TweenService:Create(Library.BlurEffect, TweenInfo.new(0.2, Enum.EasingStyle.Linear), {Size = Library.BlurSize}):Play()
        end
    else
        local tween = TweenService:Create(Library.BlurEffect, TweenInfo.new(0.2, Enum.EasingStyle.Linear), {Size = 0})
        tween:Play()
    
        task.delay(0.2, function()
            if not Library.UseBlur then
                Library.BlurEffect.Enabled = false
            end
        end)
    end
end

function Library:SetFontSize(Size)
    Library.FontSize = Size
    for _, descendant in pairs(ScreenGui:GetDescendants()) do
        if descendant:IsA("TextLabel") or descendant:IsA("TextBox") or descendant:IsA("TextButton") then
            local offset = descendant:GetAttribute("FontSizeOffset")
            if offset then
                descendant.TextSize = Size + offset
            end
        end
    end
    local mobileUI = CoreGui:FindFirstChild("LinoriaMobileUI")
    if mobileUI then
        for _, descendant in pairs(mobileUI:GetDescendants()) do
            if descendant:IsA("TextLabel") or descendant:IsA("TextBox") or descendant:IsA("TextButton") then
                local offset = descendant:GetAttribute("FontSizeOffset")
                if offset then
                    descendant.TextSize = Size + offset
                end
            end
        end
    end
end

local RainbowStep = 0
local Hue = 0

table.insert(Library.Signals, RenderStepped:Connect(function(Delta)
    RainbowStep = RainbowStep + Delta

    if RainbowStep >= (1 / 60) then
        RainbowStep = 0

        Hue = Hue + (1 / 400);
        if Hue > 1 then
            Hue = 0;
        end;

        Library.CurrentRainbowHue = Hue;
        Library.CurrentRainbowColor = Color3.fromHSV(Hue, 0.8, 1);
    end
end))

local function GetPlayersString()
    local PlayerList = Players:GetPlayers();
    for i = 1, #PlayerList do
        PlayerList[i] = PlayerList[i].Name;
    end;
    table.sort(PlayerList, function(str1, str2) return str1 < str2 end);

    return PlayerList;
end;

local function GetTeamsString()
    local TeamList = Teams:GetTeams();
    for i = 1, #TeamList do
        TeamList[i] = TeamList[i].Name;
    end;
    table.sort(TeamList, function(str1, str2) return str1 < str2 end);
    
    return TeamList;
end;

function Library:SafeCallback(f, ...)
    if (not f) then
        return;
    end;
    if not Library.NotifyOnError then
        return f(...);
    end;

    local success, event = pcall(f, ...);
    if not success then
        local _, i = event:find(":%d+: ");
        if not i then
            return Library:Notify(event);
        end;
        return Library:Notify(event:sub(i + 1), 3);
    end;
end;

function Library:AttemptSave()
    if Library.SaveManager then
        Library.SaveManager:Save();
    end;
end;

function Library:Create(Class, Properties)
    local _Instance = Class;
    if type(Class) == 'string' then
        _Instance = Instance.new(Class);
    end;
    for Property, Value in next, Properties do
        _Instance[Property] = Value;
    end;

    if _Instance:IsA("TextLabel") or _Instance:IsA("TextBox") or _Instance:IsA("TextButton") then
        if Properties.TextSize then
            _Instance:SetAttribute("FontSizeOffset", Properties.TextSize - Library.FontSize)
        else
            _Instance:SetAttribute("FontSizeOffset", 0)
        end
    end

    return _Instance;
end;

function Library:ApplyTextStroke(Inst)
    Inst.TextStrokeTransparency = 1;

    Library:Create('UIStroke', {
        Color = Color3.new(0, 0, 0);
        Thickness = 1;
        LineJoinMode = Enum.LineJoinMode.Miter;
        Parent = Inst;
    });
end;

function Library:ApplyGlow(Inst)
    if not Inst then return end
    local existing = Inst:FindFirstChild("LibGlowStroke")
    if existing then existing:Destroy() end
    local stroke = Instance.new("UIStroke")
    stroke.Name = "LibGlowStroke"
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke.LineJoinMode = Enum.LineJoinMode.Round
    stroke.Thickness = Library.MenuGlowThickness or 1.5
    stroke.Transparency = Library.MenuGlowTransparency or 0.5
    stroke.Color = Library.AccentColor
    stroke.Enabled = Library.MenuGlowEnabled ~= false
    stroke.Parent = Inst
    Library:AddToRegistry(stroke, { Color = "AccentColor" })
    return stroke
end;

function Library:CreateLabel(Properties, IsHud)
    local _Instance = Library:Create('TextLabel', {
        BackgroundTransparency = 1;
        Font = Library.Font;
        TextColor3 = Library.FontColor;
        TextSize = Library.FontSize + 2;
        TextStrokeTransparency = 0;
    });
    Library:ApplyTextStroke(_Instance);

    Library:AddToRegistry(_Instance, {
        TextColor3 = 'FontColor';
    }, IsHud);
    return Library:Create(_Instance, Properties);
end;

function Library:MakeDraggable(Instance, Cutoff, IsWindow)
    Instance.Active = true;
    Instance.InputBegan:Connect(function(Input)
        if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
            local StartPos = Instance.Position
            local DragStart = Input.Position

            if (DragStart.Y - Instance.AbsolutePosition.Y) > (Cutoff or 40) then
                return
            end

            local Dragging = true
            local HasMoved = false
            local Wireframe = nil
            local ChangedConn, EndedConn

            ChangedConn = InputService.InputChanged:Connect(function(Change)
                if Change.UserInputType == Enum.UserInputType.MouseMovement or Change == Input then
                    local Delta = Change.Position - DragStart
                    
                    if IsWindow and Library.WireframeDrag then
                        if not HasMoved and Delta.Magnitude > 2 then
                            HasMoved = true
                            
                            Wireframe = Library:Create("Frame", {
                                Size = Instance.Size,
                                Position = Instance.Position,
                                AnchorPoint = Instance.AnchorPoint,
                                BackgroundTransparency = 1,
                                Active = false,
                                ZIndex = 100000,
                                Parent = ScreenGui
                            })

                            Library:Create("UIStroke", {
                                Color = Color3.fromRGB(255, 255, 255),
                                Thickness = 1,
                                ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
                                Parent = Wireframe
                            })
                        end
                        
                        if HasMoved and Wireframe then
                            Wireframe.Position = UDim2.new(
                                StartPos.X.Scale, StartPos.X.Offset + Delta.X,
                                StartPos.Y.Scale, StartPos.Y.Offset + Delta.Y
                            )
                        end
                    else
                        Instance.Position = UDim2.new(
                            StartPos.X.Scale, StartPos.X.Offset + Delta.X,
                            StartPos.Y.Scale, StartPos.Y.Offset + Delta.Y
                        )
                    end
                end
            end)

            EndedConn = InputService.InputEnded:Connect(function(EndInput)
                if EndInput == Input or EndInput.UserInputType == Enum.UserInputType.Touch then
                    Dragging = false
                    ChangedConn:Disconnect()
                    EndedConn:Disconnect()
                    
                    if IsWindow and Library.WireframeDrag and HasMoved and Wireframe then
                        Instance.Position = Wireframe.Position
                        
                        Wireframe:Destroy()
                        Wireframe = nil
                    end
                end
            end)
        end
    end)
end;

function Library:MakeResizable(Instance, MinSize, MaxSize)
    MinSize = MinSize or Vector2.new(400, 300)
    MaxSize = MaxSize or Vector2.new(1400, 1000)

    local Grip = Library:Create('TextButton', {
        Name = 'ResizeGrip',
        Text = '',
        AutoButtonColor = false,
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(16, 16),
        Position = UDim2.new(1, -4, 1, -4),
        AnchorPoint = Vector2.new(1, 1),
        ZIndex = 25,
        Parent = Instance,
    })

    local GripIcon = Library:CreateLabel({
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(16, 16),
        Position = UDim2.new(1, 0, 1, 0),
        AnchorPoint = Vector2.new(1, 1),
        Text = '◢',
        TextColor3 = Library.OutlineColor,
        TextSize = Library.FontSize + 2,
        ZIndex = 26,
        Parent = Grip,
    })
    Library:AddToRegistry(GripIcon, {
        TextColor3 = 'OutlineColor',
    })

    Grip.InputBegan:Connect(function(Input)
        if Input.UserInputType ~= Enum.UserInputType.MouseButton1
            and Input.UserInputType ~= Enum.UserInputType.Touch then
            return
        end

        local StartSize = Instance.Size
        local DragStart = Input.Position
        local HasMoved = false
        local Wireframe = nil
        local ChangedConn, EndedConn

        ChangedConn = InputService.InputChanged:Connect(function(Change)
            if Change.UserInputType ~= Enum.UserInputType.MouseMovement and Change ~= Input then
                return
            end

            local Delta = Change.Position - DragStart
            if Delta.Magnitude <= 2 then return end
            HasMoved = true

            local newW = math.clamp(StartSize.X.Offset + Delta.X, MinSize.X, MaxSize.X)
            local newH = math.clamp(StartSize.Y.Offset + Delta.Y, MinSize.Y, MaxSize.Y)
            local newSize = UDim2.fromOffset(newW, newH)

            if Library.WireframeDrag then
                if not Wireframe then
                    Wireframe = Library:Create('Frame', {
                        Size = Instance.Size,
                        Position = Instance.Position,
                        AnchorPoint = Instance.AnchorPoint,
                        BackgroundTransparency = 1,
                        Active = false,
                        ZIndex = 100000,
                        Parent = ScreenGui,
                    })
                    Library:Create('UIStroke', {
                        Color = Color3.fromRGB(255, 255, 255),
                        Thickness = 1,
                        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
                        Parent = Wireframe,
                    })
                end
                Wireframe.Size = newSize
                Wireframe.Position = Instance.Position
            else
                Instance.Size = newSize
            end
        end)

        EndedConn = InputService.InputEnded:Connect(function(EndInput)
            if EndInput ~= Input and EndInput.UserInputType ~= Enum.UserInputType.Touch then
                return
            end

            ChangedConn:Disconnect()
            EndedConn:Disconnect()

            if Library.WireframeDrag and HasMoved and Wireframe then
                Instance.Size = Wireframe.Size
                Wireframe:Destroy()
            end
        end)
    end)
end;

function Library:AddToolTip(InfoStr, HoverInstance)
    local X, Y = Library:GetTextBounds(InfoStr, Library.Font, Library.FontSize);
    local Tooltip = Library:Create('Frame', {
        BackgroundColor3 = Library.MainColor,
        BorderColor3 = Library.OutlineColor,

        Size = UDim2.fromOffset(X + 5, Y + 4),
        ZIndex = 100,
        Parent = Library.ScreenGui,

        Visible = false,
    })

    local Label = Library:CreateLabel({
        Position = UDim2.fromOffset(3, 1),
        Size = UDim2.fromOffset(X, Y);
        TextSize = Library.FontSize;
        Text = InfoStr,
        TextColor3 = Library.FontColor,
        TextXAlignment = Enum.TextXAlignment.Left;
        ZIndex = Tooltip.ZIndex + 1,

        Parent = Tooltip;
    });
    Library:AddToRegistry(Tooltip, {
        BackgroundColor3 = 'MainColor';
        BorderColor3 = 'OutlineColor';
    });
    Library:AddToRegistry(Label, {
        TextColor3 = 'FontColor',
    });
    local IsHovering = false

    HoverInstance.MouseEnter:Connect(function()
        if Library:MouseIsOverOpenedFrame() then
            return
        end

        IsHovering = true

        Tooltip.Position = UDim2.fromOffset(Mouse.X + 15, Mouse.Y + 12)
        Tooltip.Visible = true

        while IsHovering do
            RunService.Heartbeat:Wait()
            Tooltip.Position = UDim2.fromOffset(Mouse.X + 15, Mouse.Y + 12)
        end
    end)

    HoverInstance.MouseLeave:Connect(function()
        IsHovering = false
        Tooltip.Visible = false
    end)
end

function Library:OnHighlight(HighlightInstance, Instance, Properties, PropertiesDefault)
    HighlightInstance.MouseEnter:Connect(function()
        local Reg = Library.RegistryMap[Instance];

        for Property, ColorIdx in next, Properties do
            Instance[Property] = Library[ColorIdx] or ColorIdx;

            if Reg and Reg.Properties[Property] then
                Reg.Properties[Property] = ColorIdx;
            end;
        end;
    end)

    HighlightInstance.MouseLeave:Connect(function()
        local Reg = Library.RegistryMap[Instance];

        for Property, ColorIdx in next, PropertiesDefault do
            Instance[Property] = Library[ColorIdx] or ColorIdx;

            if Reg and Reg.Properties[Property] then
                Reg.Properties[Property] = ColorIdx;
            end;
        end;
    end)
end;

function Library:MouseIsOverOpenedFrame()
    for Frame, _ in next, Library.OpenedFrames do
        local AbsPos, AbsSize = Frame.AbsolutePosition, Frame.AbsoluteSize;
        if Mouse.X >= AbsPos.X and Mouse.X <= AbsPos.X + AbsSize.X
            and Mouse.Y >= AbsPos.Y and Mouse.Y <= AbsPos.Y + AbsSize.Y then

            return true;
        end;
    end;
end;

function Library:IsMouseOverFrame(Frame)
    local AbsPos, AbsSize = Frame.AbsolutePosition, Frame.AbsoluteSize;
    if Mouse.X >= AbsPos.X and Mouse.X <= AbsPos.X + AbsSize.X
        and Mouse.Y >= AbsPos.Y and Mouse.Y <= AbsPos.Y + AbsSize.Y then

        return true;
    end;
end;

function Library:UpdateDependencyBoxes()
    for _, Depbox in next, Library.DependencyBoxes do
        Depbox:Update();
    end;
end;

function Library:MapValue(Value, MinA, MaxA, MinB, MaxB)
    return (1 - ((Value - MinA) / (MaxA - MinA))) * MinB + ((Value - MinA) / (MaxA - MinA)) * MaxB;
end;

function Library:GetTextBounds(Text, Font, Size, Resolution)
    local Bounds = TextService:GetTextSize(Text, Size, Font, Resolution or Vector2.new(1920, 1080))
    return Bounds.X, Bounds.Y
end;

function Library:GetDarkerColor(Color)
    local H, S, V = Color3.toHSV(Color);
    return Color3.fromHSV(H, S, V / 1.5);
end;

Library.AccentColorDark = Library:GetDarkerColor(Library.AccentColor);

-- Embedded menu logo (transparent PNG, white shape)
Library._LogoB64 = [[iVBORw0KGgoAAAANSUhEUgAAAbEAAAIACAYAAAAMrlL8AABBv0lEQVR4nO3deXxtVX338c8vyb0gswwyi0wKMqgMMigoIIMCCrZS4WkfKziDStVq1UergD5Ua622ilWLj9I6giKTXsFSUJAZlaKoiCizDJdR4N4k6/ljrV/2yslJcpKck7P3Wd/365VXkpOTZOdk7/Xb67d+ay0QERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERERqR/r9wGISHOFEDpqQ8ws9PpYpEwKYiIyIQWloZaHp20nzGy0w587PMPPyQNcMLPxTn6mCCiIiRQlBan8DWIQGYe595hCCEuYGvSmMLMn53iMbjj72I9RQU4mKIiJDKAsWE0KMLP1nEIIS4Gd/OnEAPcSYJP0cWuAORRYpYND+gHwUPb5eDq2G4Frs991v5ndOssxWvrdIfu+eQVhaT4FMZGGa+1dzRSoQgjrA0uBXYFtgDFgb+CZ6eO1gW17fcwzeAz4FfFvGQW+DTxBPLbzgCfN7M7pvjmEMOIfAuMKaoNPQUykYbKeCMSGekp6LfWoNgWeA6wO/Dnxet8HWIMYyKYzTtXD8c+nM0Rn7cjYNI/nATgwc2pyZXrONcC9xIB3JrAc+AlxPG1F/g3ZGJ8BYwpqg0dBTKTmZmuIQwhrEXtVOxOD1m7AVsBaxIDVzjhVcMqDSLvCjsUUqIJn/jHAyNSnT7iTGCgvAO4HvgP81syWT/kFsbc2EaAV2JpNQUykZvKg1S41GELYGNgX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]]
Library.LogoUrl = "https://raw.githubusercontent.com/sardelkovicvova-cell/illusionary-linoria/main/assets/logo.png"

function Library:_DecodeLogo()
    if Library._LogoPngData then return Library._LogoPngData end
    local data = Library._LogoB64
    if type(data) ~= "string" or #data < 100 then return nil end
    local b = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'
    local inv = {}
    for i = 1, #b do inv[string.byte(b, i)] = i - 1 end
    data = string.gsub(data, '[^%w%+%/=]', '')
    local out = {}
    local n = 0
    for i = 1, #data, 4 do
        local c1 = inv[string.byte(data, i)] or 0
        local c2 = inv[string.byte(data, i + 1)] or 0
        local c3 = inv[string.byte(data, i + 2)] or 0
        local c4 = inv[string.byte(data, i + 3)] or 0
        local v = c1 * 262144 + c2 * 4096 + c3 * 64 + c4
        n = n + 1
        out[n] = string.char(math.floor(v / 65536) % 256)
        if i + 2 <= #data and data:sub(i + 2, i + 2) ~= '=' then
            n = n + 1
            out[n] = string.char(math.floor(v / 256) % 256)
        end
        if i + 3 <= #data and data:sub(i + 3, i + 3) ~= '=' then
            n = n + 1
            out[n] = string.char(v % 256)
        end
    end
    Library._LogoPngData = table.concat(out)
    return Library._LogoPngData
end


function Library:AddToRegistry(Instance, Properties, IsHud)
    local Idx = #Library.Registry + 1;
    local Data = {
        Instance = Instance;
        Properties = Properties;
        Idx = Idx;
    };

    table.insert(Library.Registry, Data);
    Library.RegistryMap[Instance] = Data;

    if IsHud then
        table.insert(Library.HudRegistry, Data);
    end;
end;

function Library:RemoveFromRegistry(Instance)
    local Data = Library.RegistryMap[Instance];

    if Data then
        for Idx = #Library.Registry, 1, -1 do
            if Library.Registry[Idx] == Data then
                table.remove(Library.Registry, Idx);
            end;
        end;

        for Idx = #Library.HudRegistry, 1, -1 do
            if Library.HudRegistry[Idx] == Data then
                table.remove(Library.HudRegistry, Idx);
            end;
        end;

        Library.RegistryMap[Instance] = nil;
    end;
end;

function Library:UpdateColorsUsingRegistry()
    for Idx, Object in next, Library.Registry do
        for Property, ColorIdx in next, Object.Properties do
            if type(ColorIdx) == 'string' then
                Object.Instance[Property] = Library[ColorIdx];
            elseif type(ColorIdx) == 'function' then
                Object.Instance[Property] = ColorIdx()
            end
        end;
    end;
end;


function Library:SetFont(font, size)
    if typeof(font) == "EnumItem" then
        Library.Font = font
    elseif type(font) == "string" and font ~= "" then
        local ok, enumFont = pcall(function()
            return Enum.Font[font]
        end)
        if ok and enumFont then
            Library.Font = enumFont
        end
    end
    if type(size) == "number" then
        Library.FontSize = size
    end
    -- refresh existing text instances
    for _, data in next, Library.Registry do
        local inst = data.Instance
        if inst and inst.Parent then
            pcall(function()
                if inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox") then
                    inst.Font = Library.Font
                    if Library.FontSize then
                        inst.TextSize = Library.FontSize
                    end
                end
            end)
        end
    end
    -- also walk ScreenGui for labels not in registry
    if Library.ScreenGui then
        for _, inst in ipairs(Library.ScreenGui:GetDescendants()) do
            pcall(function()
                if inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox") then
                    inst.Font = Library.Font
                end
            end)
        end
    end
end

function Library:SetMenuGlow(enabled, thickness, transparency)
    Library.MenuGlowEnabled = enabled ~= false
    if type(thickness) == "number" then Library.MenuGlowThickness = thickness end
    if type(transparency) == "number" then Library.MenuGlowTransparency = transparency end
    local on = Library.MenuGlowEnabled
    if Library.WindowGlow then
        Library.WindowGlow.Enabled = on
        Library.WindowGlow.Thickness = Library.MenuGlowThickness or 1.5
        Library.WindowGlow.Transparency = Library.MenuGlowTransparency or 0.45
        Library.WindowGlow.Color = Library.AccentColor
    end
    if Library.InnerGlow then
        Library.InnerGlow.Enabled = on
        Library.InnerGlow.Color = Library.AccentColor
    end
    if Library.GlowPad then
        Library.GlowPad.Visible = on
        Library.GlowPad.BackgroundColor3 = Library.AccentColor
    end
end

function Library:GiveSignal(Signal)
    table.insert(Library.Signals, Signal)
end

function Library:Unload()
    for Idx = #Library.Signals, 1, -1 do
        local Connection = table.remove(Library.Signals, Idx)
        Connection:Disconnect()
    end

    if Library.OnUnload then
        Library.OnUnload()
    end
    
    if Library.BlurEffect then
        Library.BlurEffect:Destroy()
    end

    ScreenGui:Destroy()
end

function Library:OnUnload(Callback)
    Library.OnUnload = Callback
end

Library:GiveSignal(ScreenGui.DescendantRemoving:Connect(function(Instance)
    if Library.RegistryMap[Instance] then
        Library:RemoveFromRegistry(Instance);
    end;
end))

local BaseAddons = {};
do
    local Funcs = {};

    function Funcs:AddColorPicker(Idx, Info)
        local ToggleLabel = self.TextLabel;
        assert(Info.Default, 'AddColorPicker: Missing default value.');

        local ColorPicker = {
            Value = Info.Default;
            Transparency = Info.Transparency or 0;
            Type = 'ColorPicker';
            Title = type(Info.Title) == 'string' and Info.Title or 'Color picker',
            Callback = Info.Callback or function(Color) end;
        };

        function ColorPicker:SetHSVFromRGB(Color)
            local H, S, V = Color3.toHSV(Color);
            ColorPicker.Hue = H;
            ColorPicker.Sat = S;
            ColorPicker.Vib = V;
        end;

        ColorPicker:SetHSVFromRGB(ColorPicker.Value);
        local DisplayFrame = Library:Create('Frame', {
            BackgroundColor3 = ColorPicker.Value;
            BorderColor3 = Library:GetDarkerColor(ColorPicker.Value);
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(0, 28, 0, 14);
            ZIndex = 6;
            Parent = ToggleLabel;
        });
        local CheckerFrame = Library:Create('ImageLabel', {
            BorderSizePixel = 0;
            Size = UDim2.new(0, 27, 0, 13);
            ZIndex = 5;
            Image = 'http://www.roblox.com/asset/?id=12977615774';
            Visible = not not Info.Transparency;
            Parent = DisplayFrame;
        });

        local PickerFrameOuter = Library:Create('Frame', {
            Name = 'Color';
            BackgroundColor3 = Color3.new(1, 1, 1);
            BorderColor3 = Color3.new(0, 0, 0);
            Position = UDim2.fromOffset(DisplayFrame.AbsolutePosition.X, DisplayFrame.AbsolutePosition.Y + 18),
            Size = UDim2.fromOffset(230, Info.Transparency and 271 or 253);
            Visible = false;
            ZIndex = 15;
            Parent = ScreenGui,
        });
        DisplayFrame:GetPropertyChangedSignal('AbsolutePosition'):Connect(function()
            PickerFrameOuter.Position = UDim2.fromOffset(DisplayFrame.AbsolutePosition.X, DisplayFrame.AbsolutePosition.Y + 18);
        end)

        local PickerFrameInner = Library:Create('Frame', {
            BackgroundColor3 = Library.BackgroundColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 16;
            Parent = PickerFrameOuter;
        });
        local Highlight = Library:Create('Frame', {
            BackgroundColor3 = Library.AccentColor;
            BorderSizePixel = 0;
            Size = UDim2.new(1, 0, 0, 2);
            ZIndex = 17;
            Parent = PickerFrameInner;
        });
        local SatVibMapOuter = Library:Create('Frame', {
            BorderColor3 = Color3.new(0, 0, 0);
            Position = UDim2.new(0, 4, 0, 25);
            Size = UDim2.new(0, 200, 0, 200);
            ZIndex = 17;
            Parent = PickerFrameInner;
        });
        local SatVibMapInner = Library:Create('Frame', {
            BackgroundColor3 = Library.BackgroundColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 18;
            Parent = SatVibMapOuter;
        });
        local SatVibMap = Library:Create('ImageLabel', {
            BorderSizePixel = 0;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 18;
            Image = 'rbxassetid://4155801252';
            Parent = SatVibMapInner;
        });
        local CursorOuter = Library:Create('ImageLabel', {
            AnchorPoint = Vector2.new(0.5, 0.5);
            Size = UDim2.new(0, 6, 0, 6);
            BackgroundTransparency = 1;
            Image = 'http://www.roblox.com/asset/?id=9619665977';
            ImageColor3 = Color3.new(0, 0, 0);
            ZIndex = 19;
            Parent = SatVibMap;
        });
        local CursorInner = Library:Create('ImageLabel', {
            Size = UDim2.new(0, CursorOuter.Size.X.Offset - 2, 0, CursorOuter.Size.Y.Offset - 2);
            Position = UDim2.new(0, 1, 0, 1);
            BackgroundTransparency = 1;
            Image = 'http://www.roblox.com/asset/?id=9619665977';
            ZIndex = 20;
            Parent = CursorOuter;
        })

        local HueSelectorOuter = Library:Create('Frame', {
            BorderColor3 = Color3.new(0, 0, 0);
            Position = UDim2.new(0, 208, 0, 25);
            Size = UDim2.new(0, 15, 0, 200);
            ZIndex = 17;
            Parent = PickerFrameInner;
        });

        local HueSelectorInner = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(1, 1, 1);
            BorderSizePixel = 0;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 18;
            Parent = HueSelectorOuter;
        });
        local HueCursor = Library:Create('Frame', { 
            BackgroundColor3 = Color3.new(1, 1, 1);
            AnchorPoint = Vector2.new(0, 0.5);
            BorderColor3 = Color3.new(0, 0, 0);
            Size = UDim2.new(1, 0, 0, 1);
            ZIndex = 18;
            Parent = HueSelectorInner;
        });

        local HueBoxOuter = Library:Create('Frame', {
            BorderColor3 = Color3.new(0, 0, 0);
            Position = UDim2.fromOffset(4, 228),
            Size = UDim2.new(0.5, -6, 0, 20),
            ZIndex = 18,
            Parent = PickerFrameInner;
        });
        local HueBoxInner = Library:Create('Frame', {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 18,
            Parent = HueBoxOuter;
        });
        Library:Create('UIGradient', {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(212, 212, 212))
            });
            Rotation = 90;
            Parent = HueBoxInner;
        });

        local HueBox = Library:Create('TextBox', {
            BackgroundTransparency = 1;
            Position = UDim2.new(0, 5, 0, 0);
            Size = UDim2.new(1, -5, 1, 0);
            Font = Library.Font;
            PlaceholderColor3 = Color3.fromRGB(190, 190, 190);
            PlaceholderText = 'Hex color',
            Text = '#FFFFFF',
            TextColor3 = Library.FontColor;
            TextSize = Library.FontSize;
            TextStrokeTransparency = 0;
            TextXAlignment = Enum.TextXAlignment.Left;
            ZIndex = 20,
            Parent = HueBoxInner;
        });

        Library:ApplyTextStroke(HueBox);

        local RgbBoxBase = Library:Create(HueBoxOuter:Clone(), {
            Position = UDim2.new(0.5, 2, 0, 228),
            Size = UDim2.new(0.5, -6, 0, 20),
            Parent = PickerFrameInner
        });
        local RgbBox = Library:Create(RgbBoxBase.Frame:FindFirstChild('TextBox'), {
            Text = '255, 255, 255',
            PlaceholderText = 'RGB color',
            TextColor3 = Library.FontColor
        });
        local TransparencyBoxOuter, TransparencyBoxInner, TransparencyCursor;
        
        if Info.Transparency then 
            TransparencyBoxOuter = Library:Create('Frame', {
                BorderColor3 = Color3.new(0, 0, 0);
                Position = UDim2.fromOffset(4, 251);
                Size = UDim2.new(1, -8, 0, 15);
                ZIndex = 19;
                Parent = PickerFrameInner;
            });
            TransparencyBoxInner = Library:Create('Frame', {
                BackgroundColor3 = ColorPicker.Value;
                BorderColor3 = Library.OutlineColor;
                BorderMode = Enum.BorderMode.Inset;
                Size = UDim2.new(1, 0, 1, 0);
                ZIndex = 19;
                Parent = TransparencyBoxOuter;
            });
            Library:AddToRegistry(TransparencyBoxInner, { BorderColor3 = 'OutlineColor' });

            Library:Create('ImageLabel', {
                BackgroundTransparency = 1;
                Size = UDim2.new(1, 0, 1, 0);
                Image = 'http://www.roblox.com/asset/?id=12978095818';
                ZIndex = 20;
                Parent = TransparencyBoxInner;
            });
            TransparencyCursor = Library:Create('Frame', { 
                BackgroundColor3 = Color3.new(1, 1, 1);
                AnchorPoint = Vector2.new(0.5, 0);
                BorderColor3 = Color3.new(0, 0, 0);
                Size = UDim2.new(0, 1, 1, 0);
                ZIndex = 21;
                Parent = TransparencyBoxInner;
            });
        end;

        local DisplayLabel = Library:CreateLabel({
            Size = UDim2.new(1, 0, 0, 14);
            Position = UDim2.fromOffset(5, 5);
            TextXAlignment = Enum.TextXAlignment.Left;
            TextSize = Library.FontSize;
            Text = ColorPicker.Title,
            TextWrapped = false;
            ZIndex = 16;
            Parent = PickerFrameInner;
        });
        local ContextMenu = {}
        do
            ContextMenu.Options = {}
            ContextMenu.Container = Library:Create('Frame', {
                BorderColor3 = Color3.new(),
                ZIndex = 14,
                Visible = false,
                Parent = ScreenGui
            })

            ContextMenu.Inner = Library:Create('Frame', {
                BackgroundColor3 = Library.BackgroundColor;
                BorderColor3 = Library.OutlineColor;
                BorderMode = Enum.BorderMode.Inset;
                Size = UDim2.fromScale(1, 1);
                ZIndex = 15;
                Parent = ContextMenu.Container;
            });
            Library:Create('UIListLayout', {
                Name = 'Layout',
                FillDirection = Enum.FillDirection.Vertical;
                SortOrder = Enum.SortOrder.LayoutOrder;
                Parent = ContextMenu.Inner;
            });
            Library:Create('UIPadding', {
                Name = 'Padding',
                PaddingLeft = UDim.new(0, 4),
                Parent = ContextMenu.Inner,
            });
            local function updateMenuPosition()
                ContextMenu.Container.Position = UDim2.fromOffset(
                    (DisplayFrame.AbsolutePosition.X + DisplayFrame.AbsoluteSize.X) + 4,
                    DisplayFrame.AbsolutePosition.Y + 1
                )
            end

            local function updateMenuSize()
                local menuWidth = 60
                for i, label in next, ContextMenu.Inner:GetChildren() do
                    if label:IsA('TextLabel') then
                        menuWidth = math.max(menuWidth, label.TextBounds.X)
                    end
                end

                ContextMenu.Container.Size = UDim2.fromOffset(
                    menuWidth + 8,
                    ContextMenu.Inner.Layout.AbsoluteContentSize.Y + 4
                )
            end

            DisplayFrame:GetPropertyChangedSignal('AbsolutePosition'):Connect(updateMenuPosition)
            ContextMenu.Inner.Layout:GetPropertyChangedSignal('AbsoluteContentSize'):Connect(updateMenuSize)

            task.spawn(updateMenuPosition)
            task.spawn(updateMenuSize)

            Library:AddToRegistry(ContextMenu.Inner, {
                BackgroundColor3 = 'BackgroundColor';
                BorderColor3 = 'OutlineColor';
            });

            function ContextMenu:Show()
                self.Container.Visible = true
            end

            function ContextMenu:Hide()
                self.Container.Visible = false
            end

            function ContextMenu:AddOption(Str, Callback)
                if type(Callback) ~= 'function' then
                    Callback = function() end
                end

                local Button = Library:CreateLabel({
                    Active = false;
                    Size = UDim2.new(1, 0, 0, 15);
                    TextSize = Library.FontSize - 1;
                    Text = Str;
                    ZIndex = 16;
                    Parent = self.Inner;
                    TextXAlignment = Enum.TextXAlignment.Left,
                });
                Library:OnHighlight(Button, Button, 
                    { TextColor3 = 'AccentColor' },
                    { TextColor3 = 'FontColor' }
                );
                Button.InputBegan:Connect(function(Input)
                    if Input.UserInputType ~= Enum.UserInputType.MouseButton1 and Input.UserInputType ~= Enum.UserInputType.Touch then
                        return
                    end

                    Callback()
                end)
            end

            ContextMenu:AddOption('Copy color', function()
                Library.ColorClipboard = ColorPicker.Value
                Library:Notify('Copied color!', 2)
            end)

            ContextMenu:AddOption('Paste color', function()
                if not Library.ColorClipboard then
                    return Library:Notify('You have not copied a color!', 2)
                end
                ColorPicker:SetValueRGB(Library.ColorClipboard)
            end)


            ContextMenu:AddOption('Copy HEX', function()
                pcall(setclipboard, ColorPicker.Value:ToHex())
                Library:Notify('Copied hex code to clipboard!', 2)
            end)

            ContextMenu:AddOption('Copy RGB', function()
                pcall(setclipboard, table.concat({ math.floor(ColorPicker.Value.R * 255), math.floor(ColorPicker.Value.G * 255), math.floor(ColorPicker.Value.B * 255) }, ', '))
                Library:Notify('Copied RGB values to clipboard!', 2)
            end)

        end

        Library:AddToRegistry(PickerFrameInner, { BackgroundColor3 = 'BackgroundColor'; BorderColor3 = 'OutlineColor'; });
        Library:AddToRegistry(Highlight, { BackgroundColor3 = 'AccentColor'; });
        Library:AddToRegistry(SatVibMapInner, { BackgroundColor3 = 'BackgroundColor'; BorderColor3 = 'OutlineColor'; });
        Library:AddToRegistry(HueBoxInner, { BackgroundColor3 = 'MainColor'; BorderColor3 = 'OutlineColor'; });
        Library:AddToRegistry(RgbBoxBase.Frame, { BackgroundColor3 = 'MainColor'; BorderColor3 = 'OutlineColor'; });
        Library:AddToRegistry(RgbBox, { TextColor3 = 'FontColor', });
        Library:AddToRegistry(HueBox, { TextColor3 = 'FontColor', });

        local SequenceTable = {};
        for Hue = 0, 1, 0.1 do
            table.insert(SequenceTable, ColorSequenceKeypoint.new(Hue, Color3.fromHSV(Hue, 1, 1)));
        end;

        local HueSelectorGradient = Library:Create('UIGradient', {
            Color = ColorSequence.new(SequenceTable);
            Rotation = 90;
            Parent = HueSelectorInner;
        });
        HueBox.FocusLost:Connect(function(enter)
            if enter then
                local success, result = pcall(Color3.fromHex, HueBox.Text)
                if success and typeof(result) == 'Color3' then
                    ColorPicker.Hue, ColorPicker.Sat, ColorPicker.Vib = Color3.toHSV(result)
                end
            end

            ColorPicker:Display()
        end)

        RgbBox.FocusLost:Connect(function(enter)
            if enter then
                local r, g, b = RgbBox.Text:match('(%d+),%s*(%d+),%s*(%d+)')
                if r and g and b then
                    ColorPicker.Hue, ColorPicker.Sat, ColorPicker.Vib = Color3.toHSV(Color3.fromRGB(r, g, b))
                end
            end

            ColorPicker:Display()
        end)

        function ColorPicker:Display()
            ColorPicker.Value = Color3.fromHSV(ColorPicker.Hue, ColorPicker.Sat, ColorPicker.Vib);
            SatVibMap.BackgroundColor3 = Color3.fromHSV(ColorPicker.Hue, 1, 1);

            Library:Create(DisplayFrame, {
                BackgroundColor3 = ColorPicker.Value;
                BackgroundTransparency = ColorPicker.Transparency;
                BorderColor3 = Library:GetDarkerColor(ColorPicker.Value);
            });
            if TransparencyBoxInner then
                TransparencyBoxInner.BackgroundColor3 = ColorPicker.Value;
                TransparencyCursor.Position = UDim2.new(1 - ColorPicker.Transparency, 0, 0, 0);
            end;

            CursorOuter.Position = UDim2.new(ColorPicker.Sat, 0, 1 - ColorPicker.Vib, 0);
            HueCursor.Position = UDim2.new(0, 0, ColorPicker.Hue, 0);

            HueBox.Text = '#' .. ColorPicker.Value:ToHex()
            RgbBox.Text = table.concat({ math.floor(ColorPicker.Value.R * 255), math.floor(ColorPicker.Value.G * 255), math.floor(ColorPicker.Value.B * 255) }, ', ')

            Library:SafeCallback(ColorPicker.Callback, ColorPicker.Value);
            Library:SafeCallback(ColorPicker.Changed, ColorPicker.Value);
        end;

        function ColorPicker:OnChanged(Func)
            ColorPicker.Changed = Func;
            Func(ColorPicker.Value)
        end;

        function ColorPicker:Show()
            for Frame, Val in next, Library.OpenedFrames do
                if Frame.Name == 'Color' then
                    Frame.Visible = false;
                    Library.OpenedFrames[Frame] = nil;
                end;
            end;

            PickerFrameOuter.Visible = true;
            Library.OpenedFrames[PickerFrameOuter] = true;
        end;
        function ColorPicker:Hide()
            PickerFrameOuter.Visible = false;
            Library.OpenedFrames[PickerFrameOuter] = nil;
        end;
        function ColorPicker:SetValue(HSV, Transparency)
            local Color = Color3.fromHSV(HSV[1], HSV[2], HSV[3]);
            ColorPicker.Transparency = Transparency or 0;
            ColorPicker:SetHSVFromRGB(Color);
            ColorPicker:Display();
        end;

        function ColorPicker:SetValueRGB(Color, Transparency)
            ColorPicker.Transparency = Transparency or 0;
            ColorPicker:SetHSVFromRGB(Color);
            ColorPicker:Display();
        end;

        SatVibMap.InputBegan:Connect(function(Input)
            if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                local function UpdateColor(PosX, PosY)
                    local MinX = SatVibMap.AbsolutePosition.X;
                    local MaxX = MinX + SatVibMap.AbsoluteSize.X;
                    local MouseX = math.clamp(PosX, MinX, MaxX);

                    local MinY = SatVibMap.AbsolutePosition.Y;
                    local MaxY = MinY + SatVibMap.AbsoluteSize.Y;
                    local MouseY = math.clamp(PosY, MinY, MaxY);

                    ColorPicker.Sat = (MouseX - MinX) / (MaxX - MinX);
                    ColorPicker.Vib = 1 - ((MouseY - MinY) / (MaxY - MinY));
                    ColorPicker:Display();
                end

                UpdateColor(Input.Position.X, Input.Position.Y)

                local ChangedConn = InputService.InputChanged:Connect(function(Change)
                    if Change.UserInputType == Enum.UserInputType.MouseMovement or Change == Input then
                        UpdateColor(Change.Position.X, Change.Position.Y)
                    end
                end)

                local EndedConn
                EndedConn = InputService.InputEnded:Connect(function(EndInput)
                    if EndInput == Input or EndInput.UserInputType == Enum.UserInputType.Touch then
                        ChangedConn:Disconnect()
                        EndedConn:Disconnect()
                        Library:AttemptSave()
                    end
                end)
            end
        end);
        HueSelectorInner.InputBegan:Connect(function(Input)
            if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                local function UpdateHue(PosY)
                    local MinY = HueSelectorInner.AbsolutePosition.Y;
                    local MaxY = MinY + HueSelectorInner.AbsoluteSize.Y;
                    local MouseY = math.clamp(PosY, MinY, MaxY);

                    ColorPicker.Hue = ((MouseY - MinY) / (MaxY - MinY));
                    ColorPicker:Display();
                end

                UpdateHue(Input.Position.Y)

                local ChangedConn = InputService.InputChanged:Connect(function(Change)
                    if Change.UserInputType == Enum.UserInputType.MouseMovement or Change == Input then
                        UpdateHue(Change.Position.Y)
                    end
                end)

                local EndedConn
                EndedConn = InputService.InputEnded:Connect(function(EndInput)
                    if EndInput == Input or EndInput.UserInputType == Enum.UserInputType.Touch then
                        ChangedConn:Disconnect()
                        EndedConn:Disconnect()
                        Library:AttemptSave()
                    end
                end)
            end
        end);
        DisplayFrame.InputBegan:Connect(function(Input)
            if (Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch) and not Library:MouseIsOverOpenedFrame() then
                if PickerFrameOuter.Visible then
                    ColorPicker:Hide()
                else
                    ContextMenu:Hide()
                    ColorPicker:Show()
                end;
            elseif Input.UserInputType == Enum.UserInputType.MouseButton2 and not Library:MouseIsOverOpenedFrame() then
                ContextMenu:Show()
                ColorPicker:Hide()
            end
        end);

        if TransparencyBoxInner then
            TransparencyBoxInner.InputBegan:Connect(function(Input)
                if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                    local function UpdateAlpha(PosX)
                        local MinX = TransparencyBoxInner.AbsolutePosition.X;
                        local MaxX = MinX + TransparencyBoxInner.AbsoluteSize.X;
                        local MouseX = math.clamp(PosX, MinX, MaxX);

                        ColorPicker.Transparency = 1 - ((MouseX - MinX) / (MaxX - MinX));
                        ColorPicker:Display();
                    end

                    UpdateAlpha(Input.Position.X)

                    local ChangedConn = InputService.InputChanged:Connect(function(Change)
                        if Change.UserInputType == Enum.UserInputType.MouseMovement or Change == Input then
                            UpdateAlpha(Change.Position.X)
                        end
                    end)

                    local EndedConn
                    EndedConn = InputService.InputEnded:Connect(function(EndInput)
                        if EndInput == Input or EndInput.UserInputType == Enum.UserInputType.Touch then
                            ChangedConn:Disconnect()
                            EndedConn:Disconnect()
                            Library:AttemptSave()
                        end
                    end)
                end
            end);
        end;

        Library:GiveSignal(InputService.InputBegan:Connect(function(Input)
            if (Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch) then
                local AbsPos, AbsSize = PickerFrameOuter.AbsolutePosition, PickerFrameOuter.AbsoluteSize;
                local DFPos = DisplayFrame.AbsolutePosition;
                local DFSize = DisplayFrame.AbsoluteSize;

                if Mouse.X < AbsPos.X or Mouse.X > AbsPos.X + AbsSize.X
                    or Mouse.Y < DFPos.Y or Mouse.Y > AbsPos.Y + AbsSize.Y then

                    if not (Mouse.X >= DFPos.X and Mouse.X <= DFPos.X + DFSize.X
                        and Mouse.Y >= DFPos.Y and Mouse.Y <= DFPos.Y + DFSize.Y) then
                        ColorPicker:Hide();
                    end
                end;

                if not Library:IsMouseOverFrame(ContextMenu.Container) then
                    ContextMenu:Hide()
                end
            end;

            if Input.UserInputType == Enum.UserInputType.MouseButton2 and ContextMenu.Container.Visible then
                if not Library:IsMouseOverFrame(ContextMenu.Container) and not Library:IsMouseOverFrame(DisplayFrame) then
                    ContextMenu:Hide()
                end
            end
        end))

        function ColorPicker:GetTransparency()
            return ColorPicker.Transparency;
        end;

        function ColorPicker:OnTransparencyChanged(Func)
            ColorPicker.TransparencyChanged = Func;
            Func(ColorPicker.Transparency);
        end;

        local _OrigDisplay = ColorPicker.Display;
        ColorPicker.Display = function(self)
            _OrigDisplay(self);
            Library:SafeCallback(ColorPicker.TransparencyChanged, ColorPicker.Transparency);
        end;

        ColorPicker:Display();
        ColorPicker.DisplayFrame = DisplayFrame

        Options[Idx] = ColorPicker;

        return self;
    end;

    function Funcs:AddColorPickerAlpha(Idx, Info)
        Info = Info or {};
        if Info.Transparency == nil then
            Info.Transparency = 0;
        end;
        return Funcs.AddColorPicker(self, Idx, Info);
    end;

    function Funcs:AddKeyPicker(Idx, Info)
        local ParentObj = self;
        local ToggleLabel = self.TextLabel;
        local Container = self.Container;

        assert(Info.Default, 'AddKeyPicker: Missing default value.');

        local KeyPicker = {
            Value = Info.Default;
            Toggled = false;
            Mode = Info.Mode or 'Toggle';
            Type = 'KeyPicker';
            Callback = Info.Callback or function(Value) end;
            ChangedCallback = Info.ChangedCallback or function(New) end;

            SyncToggleState = Info.SyncToggleState or false;
        };
        if KeyPicker.SyncToggleState then
            Info.Modes = { 'Toggle' }
            Info.Mode = 'Toggle'
        end

        local PickOuter = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            AnchorPoint = Vector2.new(1, 0.5);
            Position = UDim2.new(1, -2, 0.5, 0);
            Size = UDim2.new(0, 28, 0, 15);
            ZIndex = 6;
            Parent = ToggleLabel;
        });
        local PickInner = Library:Create('Frame', {
            BackgroundColor3 = Library.BackgroundColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 7;
            Parent = PickOuter;
        });
        Library:AddToRegistry(PickInner, {
            BackgroundColor3 = 'BackgroundColor';
            BorderColor3 = 'OutlineColor';
        });
        local DisplayLabel = Library:CreateLabel({
            Size = UDim2.new(1, 0, 1, 0);
            TextSize = Library.FontSize - 1;
            Text = Info.Default;
            TextWrapped = true;
            ZIndex = 8;
            Parent = PickInner;
        });
        local ModeSelectOuter = Library:Create('Frame', {
            BorderColor3 = Color3.new(0, 0, 0);
            Position = UDim2.fromOffset(ToggleLabel.AbsolutePosition.X + ToggleLabel.AbsoluteSize.X + 4, ToggleLabel.AbsolutePosition.Y + 1);
            Size = UDim2.new(0, 60, 0, 45 + 2);
            Visible = false;
            ZIndex = 14;
            Parent = ScreenGui;
        });
        ToggleLabel:GetPropertyChangedSignal('AbsolutePosition'):Connect(function()
            ModeSelectOuter.Position = UDim2.fromOffset(ToggleLabel.AbsolutePosition.X + ToggleLabel.AbsoluteSize.X + 4, ToggleLabel.AbsolutePosition.Y + 1);
        end);
        local ModeSelectInner = Library:Create('Frame', {
            BackgroundColor3 = Library.BackgroundColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 15;
            Parent = ModeSelectOuter;
        });
        Library:AddToRegistry(ModeSelectInner, {
            BackgroundColor3 = 'BackgroundColor';
            BorderColor3 = 'OutlineColor';
        });
        Library:Create('UIListLayout', {
            FillDirection = Enum.FillDirection.Vertical;
            SortOrder = Enum.SortOrder.LayoutOrder;
            Parent = ModeSelectInner;
        });
        local KeybindEntry = Library:Create('Frame', {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 18),
            Visible = false,
            ZIndex = 110,
            Parent = Library.KeybindContainer,
        })

        local ContainerLabel = Library:CreateLabel({
            Position = UDim2.new(0, 2, 0, 0),
            Size = UDim2.new(1, -4, 1, 0),
            Font = Library.KeybindConfig.Font,
            TextSize = Library.KeybindConfig.FontSize,
            TextColor3 = Library.KeybindConfig.TextColor,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 111,
            Parent = KeybindEntry,
        }, true)

        local Modes = Info.Modes or { 'Always', 'Toggle', 'Hold' };
        local ModeButtons = {};

        for Idx, Mode in next, Modes do
            local ModeButton = {};
            local Label = Library:CreateLabel({
                Active = false;
                Size = UDim2.new(1, 0, 0, 15);
                TextSize = Library.FontSize - 1;
                Text = Mode;
                ZIndex = 16;
                Parent = ModeSelectInner;
            });
            function ModeButton:Select()
                for _, Button in next, ModeButtons do
                    Button:Deselect();
                end;

                KeyPicker.Mode = Mode;

                Label.TextColor3 = Library.AccentColor;
                Library.RegistryMap[Label].Properties.TextColor3 = 'AccentColor';

                ModeSelectOuter.Visible = false;
            end;
            function ModeButton:Deselect()
                KeyPicker.Mode = nil;
                Label.TextColor3 = Library.FontColor;
                Library.RegistryMap[Label].Properties.TextColor3 = 'FontColor';
            end;

            Label.InputBegan:Connect(function(Input)
                if (Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch) then
                    ModeButton:Select();
                    Library:AttemptSave();
                end;
            end);
            if Mode == KeyPicker.Mode then
                ModeButton:Select();
            end;

            ModeButtons[Mode] = ModeButton;
        end;

        function KeyPicker:Update()
            if Info.NoUI then
                return;
            end;

            local State = KeyPicker:GetState();

            local displayKey = (KeyPicker.Value == 'None') and '...' or KeyPicker.Value
            ContainerLabel.Font = Library.KeybindConfig.Font
            ContainerLabel.TextSize = Library.KeybindConfig.FontSize
            ContainerLabel.Text = string.format('[%s] %s (%s)', displayKey, Info.Text, KeyPicker.Mode);
            local kbMode = Library.KeybindMode or 'All'
            if kbMode == 'Active' then
                KeybindEntry.Visible = State == true
            elseif kbMode == 'Toggled' then
                local parentOn = false
                if ParentObj and ParentObj.Type == 'Toggle' then
                    parentOn = ParentObj.Value == true
                elseif KeyPicker.SyncToggleState and ParentObj then
                    parentOn = ParentObj.Value == true
                else
                    parentOn = true
                end
                KeybindEntry.Visible = parentOn
            else
                KeybindEntry.Visible = true
            end

            ContainerLabel.TextColor3 = State and Library.AccentColor or Library.FontColor;
            Library.RegistryMap[ContainerLabel].Properties.TextColor3 = State and 'AccentColor' or 'FontColor';

            local YSize = 0
            local XSize = 0

            for _, Frame in next, Library.KeybindContainer:GetChildren() do
                if Frame:IsA('Frame') and Frame.Visible then
                    YSize = YSize + 18;
                    local LabelChild = Frame:FindFirstChildOfClass('TextLabel')
                    if LabelChild and (LabelChild.TextBounds.X + 20 > XSize) then
                        XSize = LabelChild.TextBounds.X + 20 
                    end
                end;
            end;

            Library.KeybindFrame.Size = UDim2.new(0, math.max(XSize + 10 + 15, 210), 0, YSize + 23)
        end;
        function KeyPicker:GetState()
            if KeyPicker.Mode == 'Always' then
                return true;
            elseif KeyPicker.Mode == 'Hold' then
                if KeyPicker.Value == 'None' then
                    return false;
                end

                local Key = KeyPicker.Value;
                if Key == 'MB1' or Key == 'MB2' or Key == 'Touch' then
                    return Key == 'MB1' and InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
                        or Key == 'MB2' and InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
                        or Key == 'Touch' and true
                else
                    return InputService:IsKeyDown(Enum.KeyCode[KeyPicker.Value]);
                end;
            else
                return KeyPicker.Toggled;
            end;
        end;

        function KeyPicker:SetValue(Data)
            local Key, Mode = Data[1], Data[2];
            DisplayLabel.Text = Key;
            KeyPicker.Value = Key;
            ModeButtons[Mode]:Select();
            KeyPicker:Update();
        end;

        function KeyPicker:OnClick(Callback)
            KeyPicker.Clicked = Callback
        end

        function KeyPicker:OnChanged(Callback)
            KeyPicker.Changed = Callback
            Callback(KeyPicker.Value)
        end

        if ParentObj.Addons then
            table.insert(ParentObj.Addons, KeyPicker)
            table.insert(Library.KeyPickerList, KeyPicker)
        end

        function KeyPicker:DoClick()
            if ParentObj.Type == 'Toggle' and KeyPicker.SyncToggleState then
                ParentObj:SetValue(not ParentObj.Value)
            end

            Library:SafeCallback(KeyPicker.Callback, KeyPicker.Toggled)
            Library:SafeCallback(KeyPicker.Clicked, KeyPicker.Toggled)
        end

        local Picking = false;
        PickOuter.InputBegan:Connect(function(Input)
            if (Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch) and not Library:MouseIsOverOpenedFrame() then
                Picking = true;

                DisplayLabel.Text = '';

                local Break;
                local Text = '';

                task.spawn(function()
                    while (not Break) do
                        if Text == '...' then
                            Text = '';
                        end;

                        Text = Text .. '.';
                        DisplayLabel.Text = Text;

                        wait(0.4);
                    end;
                end);

                wait(0.2);

                local Event;
                Event = InputService.InputBegan:Connect(function(Input)
                    local Key;

                    if Input.UserInputType == Enum.UserInputType.Keyboard then
                        Key = Input.KeyCode.Name;
                    elseif Input.UserInputType == Enum.UserInputType.MouseButton1 then
                        Key = 'MB1';
                    elseif Input.UserInputType == Enum.UserInputType.MouseButton2 then
                        Key = 'MB2';
                    elseif Input.UserInputType == Enum.UserInputType.Touch then
                        Key = 'Touch';
                    end;

                    Break = true;
                    Picking = false;

                    DisplayLabel.Text = Key;
                    KeyPicker.Value = Key;
                    Library:SafeCallback(KeyPicker.ChangedCallback, Input.KeyCode or Input.UserInputType)
                    Library:SafeCallback(KeyPicker.Changed, Input.KeyCode or Input.UserInputType)

                    Library:AttemptSave();
                    Event:Disconnect();
                end);
            elseif Input.UserInputType == Enum.UserInputType.MouseButton2 and not Library:MouseIsOverOpenedFrame() then
                ModeSelectOuter.Visible = true;
            end;
        end);

        Library:GiveSignal(InputService.InputBegan:Connect(function(Input)
            if (not Picking) then
                if KeyPicker.Mode == 'Toggle' then
                    local Key = KeyPicker.Value;

                    if Key == 'MB1' or Key == 'MB2' or Key == 'Touch' then
                        if Key == 'MB1' and Input.UserInputType == Enum.UserInputType.MouseButton1
                        or Key == 'MB2' and Input.UserInputType == Enum.UserInputType.MouseButton2 
                        or Key == 'Touch' and Input.UserInputType == Enum.UserInputType.Touch then
                            KeyPicker.Toggled = not KeyPicker.Toggled
                            KeyPicker:DoClick()
                        end;
                    elseif Input.UserInputType == Enum.UserInputType.Keyboard then
                        if Input.KeyCode.Name == Key then
                            KeyPicker.Toggled = not KeyPicker.Toggled;
                            KeyPicker:DoClick()
                        end;
                    end;
                end;

                KeyPicker:Update();
            end;
            if (Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch) then
                local AbsPos, AbsSize = ModeSelectOuter.AbsolutePosition, ModeSelectOuter.AbsoluteSize;
                if Mouse.X < AbsPos.X or Mouse.X > AbsPos.X + AbsSize.X
                    or Mouse.Y < (AbsPos.Y - 20 - 1) or Mouse.Y > AbsPos.Y + AbsSize.Y then

                    ModeSelectOuter.Visible = false;
                end;
            end;
        end))

        Library:GiveSignal(InputService.InputEnded:Connect(function(Input)
            if (not Picking) then
                KeyPicker:Update();
            end;
        end))

        KeyPicker:Update();
        Options[Idx] = KeyPicker;

        return self;
    end;

    BaseAddons.__index = Funcs;
    BaseAddons.__namecall = function(Table, Key, ...)
        return Funcs[Key](...);
    end;
end;

local BaseGroupbox = {};

do
    local Funcs = {};
    function Funcs:AddBlank(Size)
        local Groupbox = self;
        local Container = Groupbox.Container;
        Library:Create('Frame', {
            BackgroundTransparency = 1;
            Size = UDim2.new(1, 0, 0, Size);
            ZIndex = 1;
            Parent = Container;
        });
    end;

    function Funcs:AddRow(Columns)
        local Groupbox = self
        local Container = Groupbox.Container

        local ColumnsCount = type(Columns) == 'number' and math.max(1, Columns) or 2

        local RowOuter = Library:Create('Frame', {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 0),
            ZIndex = 1,
            Parent = Container
        })

        Library:Create('UIListLayout', {
            FillDirection = Enum.FillDirection.Horizontal,
            SortOrder = Enum.SortOrder.LayoutOrder,
            Padding = UDim.new(0, 8),
            Parent = RowOuter
        })

        local Boxes = {}

        for i = 1, ColumnsCount do
            local Box = { Type = 'Groupbox' }

            local BoxContainer = Library:Create('Frame', {
                BackgroundTransparency = 1,
                Size = UDim2.new(1 / ColumnsCount, -((ColumnsCount - 1) * 8) / ColumnsCount, 1, 0),
                ZIndex = 1,
                Parent = RowOuter
            })

            local BoxLayout = Library:Create('UIListLayout', {
                FillDirection = Enum.FillDirection.Vertical,
                SortOrder = Enum.SortOrder.LayoutOrder,
                Padding = UDim.new(0, 4),
                Parent = BoxContainer
            })

            Box.Container = BoxContainer
            setmetatable(Box, BaseGroupbox)

            function Box:Resize()
                local maxHeight = 0
                for _, child in next, RowOuter:GetChildren() do
                    if child:IsA('Frame') then
                        local layout = child:FindFirstChildOfClass('UIListLayout')
                        if layout and layout.AbsoluteContentSize.Y > maxHeight then
                            maxHeight = layout.AbsoluteContentSize.Y
                        end
                    end
                end
                RowOuter.Size = UDim2.new(1, 0, 0, maxHeight)
                if Groupbox.Resize then
                    Groupbox:Resize()
                end
            end

            BoxLayout:GetPropertyChangedSignal('AbsoluteContentSize'):Connect(function()
                Box:Resize()
            end)

            table.insert(Boxes, Box)
        end

        Groupbox:AddBlank(1)
        if Groupbox.Resize then Groupbox:Resize() end

        return unpack(Boxes)
    end;
    function Funcs:AddLabel(Text, DoesWrap)
        local Label = {};

        local Groupbox = self;
        local Container = Groupbox.Container;

        local TextLabel = Library:CreateLabel({
            Size = UDim2.new(1, -4, 0, 15);
            TextSize = Library.FontSize;
            Text = Text;
            TextWrapped = DoesWrap or false,
            TextXAlignment = Enum.TextXAlignment.Left;
            ZIndex = 5;
            Parent = Container;
        });
        if DoesWrap then
            local Y = select(2, Library:GetTextBounds(Text, Library.Font, Library.FontSize, Vector2.new(TextLabel.AbsoluteSize.X, math.huge)))
            TextLabel.Size = UDim2.new(1, -4, 0, Y)
        else
            Library:Create('UIListLayout', {
                Padding = UDim.new(0, 4);
                FillDirection = Enum.FillDirection.Horizontal;
                HorizontalAlignment = Enum.HorizontalAlignment.Right;
                SortOrder = Enum.SortOrder.LayoutOrder;
                Parent = TextLabel;
            });
        end

        Label.TextLabel = TextLabel;
        Label.Container = Container;
        function Label:SetText(Text)
            TextLabel.Text = Text

            if DoesWrap then
                local Y = select(2, Library:GetTextBounds(Text, Library.Font, Library.FontSize, Vector2.new(TextLabel.AbsoluteSize.X, math.huge)))
                TextLabel.Size = UDim2.new(1, -4, 0, Y)
            end

            Groupbox:Resize();
        end

        if (not DoesWrap) then
            setmetatable(Label, BaseAddons);
        end

        Groupbox:AddBlank(5);
        Groupbox:Resize();

        return Label;
    end;
    function Funcs:AddButton(...)
        local Button = {};
        local function ProcessButtonParams(Class, Obj, ...)
            local Props = select(1, ...)
            if type(Props) == 'table' then
                Obj.Text = Props.Text
                Obj.Func = Props.Func
                Obj.DoubleClick = Props.DoubleClick
                Obj.Tooltip = Props.Tooltip
            else
                Obj.Text = select(1, ...)
                Obj.Func = select(2, ...)
            end

            assert(type(Obj.Func) == 'function', 'AddButton: `Func` callback is missing.');
        end

        ProcessButtonParams('Button', Button, ...)

        local Groupbox = self;
        local Container = Groupbox.Container;

        local function CreateBaseButton(Button)
            local Outer = Library:Create('Frame', {
                BackgroundColor3 = Color3.new(0, 0, 0);
                BorderColor3 = Color3.new(0, 0, 0);
                Size = UDim2.new(1, -4, 0, 20);
                ZIndex = 5;
            });
            local Inner = Library:Create('Frame', {
                BackgroundColor3 = Library.MainColor;
                BorderColor3 = Library.OutlineColor;
                BorderMode = Enum.BorderMode.Inset;
                Size = UDim2.new(1, 0, 1, 0);
                ZIndex = 6;
                Parent = Outer;
            });
            local Label = Library:CreateLabel({
                Size = UDim2.new(1, 0, 1, 0);
                TextSize = Library.FontSize;
                Text = Button.Text;
                ZIndex = 6;
                Parent = Inner;
            });

            Library:Create('UIGradient', {
                Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
                    ColorSequenceKeypoint.new(1, Color3.fromRGB(212, 212, 212))
                });
                Rotation = 90;
                Parent = Inner;
            });
            Library:AddToRegistry(Outer, {
                BorderColor3 = 'Black';
            });
            Library:AddToRegistry(Inner, {
                BackgroundColor3 = 'MainColor';
                BorderColor3 = 'OutlineColor';
            });
            Library:OnHighlight(Outer, Outer,
                { BorderColor3 = 'AccentColor' },
                { BorderColor3 = 'Black' }
            );
            return Outer, Inner, Label
        end

        local function InitEvents(Button)
            local function WaitForEvent(event, timeout, validator)
                local bindable = Instance.new('BindableEvent')
                local connection = event:Once(function(...)

                    if type(validator) == 'function' and validator(...) then
                        bindable:Fire(true)
                    else
                        bindable:Fire(false)
                    end
                end)
                task.delay(timeout, function()
                    connection:disconnect()
                    bindable:Fire(false)
                end)
                return bindable.Event:Wait()
            end

            local function ValidateClick(Input)
                if Library:MouseIsOverOpenedFrame() then
                    return false
                end

                if Input.UserInputType ~= Enum.UserInputType.MouseButton1 and Input.UserInputType ~= Enum.UserInputType.Touch then
                    return false
                end

                return true
            end

            Button.Outer.InputBegan:Connect(function(Input)
                if not ValidateClick(Input) then return end
 
                if Button.Locked then return end

                if Button.DoubleClick then
                    Library:RemoveFromRegistry(Button.Label)
                    Library:AddToRegistry(Button.Label, { TextColor3 = 'AccentColor' })

                    Button.Label.TextColor3 = Library.AccentColor
                    Button.Label.Text = 'Are you sure?'
                    Button.Locked = true

                    local clicked = WaitForEvent(Button.Outer.InputBegan, 0.5, ValidateClick)

                    Library:RemoveFromRegistry(Button.Label)
                    Library:AddToRegistry(Button.Label, { TextColor3 = 'FontColor' })

                    Button.Label.TextColor3 = Library.FontColor
                    Button.Label.Text = Button.Text
                    task.defer(rawset, Button, 'Locked', false)

                    if clicked then
                        Library:SafeCallback(Button.Func)
                    end

                    return
                end

                Library:SafeCallback(Button.Func);
            end)
        end

        Button.Outer, Button.Inner, Button.Label = CreateBaseButton(Button)
        Button.Outer.Parent = Container

        InitEvents(Button)

        function Button:AddTooltip(tooltip)
            if type(tooltip) == 'string' then
                Library:AddToolTip(tooltip, self.Outer)
            end
            return self
        end

        function Button:AddButton(...)
            local SubButton = {}

            ProcessButtonParams('SubButton', SubButton, ...)

            self.Outer.Size = UDim2.new(0.5, -2, 0, 20)

            SubButton.Outer, SubButton.Inner, SubButton.Label = CreateBaseButton(SubButton)

            SubButton.Outer.Position = UDim2.new(1, 3, 0, 0)
            SubButton.Outer.Size = UDim2.fromOffset(self.Outer.AbsoluteSize.X - 2, self.Outer.AbsoluteSize.Y)
            SubButton.Outer.Parent = self.Outer

            function SubButton:AddTooltip(tooltip)
                if type(tooltip) == 'string' then
                    Library:AddToolTip(tooltip, self.Outer)
                 end
                return SubButton
            end

            if type(SubButton.Tooltip) == 'string' then
                SubButton:AddTooltip(SubButton.Tooltip)
            end

            InitEvents(SubButton)
            return SubButton
        end

        if type(Button.Tooltip) == 'string' then
            Button:AddTooltip(Button.Tooltip)
        end

        Groupbox:AddBlank(5);
        Groupbox:Resize();

        return Button;
    end;

    function Funcs:AddDivider()
        local Groupbox = self;
        local Container = self.Container

        local Divider = {
            Type = 'Divider',
        }

        Groupbox:AddBlank(2);
        local DividerOuter = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            Size = UDim2.new(1, -4, 0, 5);
            ZIndex = 5;
            Parent = Container;
        });
        local DividerInner = Library:Create('Frame', {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 6;
            Parent = DividerOuter;
        });
        Library:AddToRegistry(DividerOuter, {
            BorderColor3 = 'Black';
        });
        Library:AddToRegistry(DividerInner, {
            BackgroundColor3 = 'MainColor';
            BorderColor3 = 'OutlineColor';
        });
        Groupbox:AddBlank(9);
        Groupbox:Resize();
    end

    function Funcs:AddInput(Idx, Info)
        assert(Info.Text, 'AddInput: Missing `Text` string.')

        local Textbox = {
            Value = Info.Default or '';
            Numeric = Info.Numeric or false;
            Finished = Info.Finished or false;
            Type = 'Input';
            Callback = Info.Callback or function(Value) end;
        };
        local Groupbox = self;
        local Container = Groupbox.Container;

        local InputLabel = Library:CreateLabel({
            Size = UDim2.new(1, 0, 0, 15);
            TextSize = Library.FontSize;
            Text = Info.Text;
            TextXAlignment = Enum.TextXAlignment.Left;
            ZIndex = 5;
            Parent = Container;
        });

        Groupbox:AddBlank(1);

        local TextBoxOuter = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            Size = UDim2.new(1, -4, 0, 20);
            ZIndex = 5;
            Parent = Container;
        });
        local TextBoxInner = Library:Create('Frame', {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 6;
            Parent = TextBoxOuter;
        });
        Library:AddToRegistry(TextBoxInner, {
            BackgroundColor3 = 'MainColor';
            BorderColor3 = 'OutlineColor';
        });
        Library:OnHighlight(TextBoxOuter, TextBoxOuter,
            { BorderColor3 = 'AccentColor' },
            { BorderColor3 = 'Black' }
        );
        if type(Info.Tooltip) == 'string' then
            Library:AddToolTip(Info.Tooltip, TextBoxOuter)
        end

        Library:Create('UIGradient', {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(212, 212, 212))
            });
            Rotation = 90;
            Parent = TextBoxInner;
        });
        local Container = Library:Create('Frame', {
            BackgroundTransparency = 1;
            ClipsDescendants = true;

            Position = UDim2.new(0, 5, 0, 0);
            Size = UDim2.new(1, -5, 1, 0);

            ZIndex = 7;
            Parent = TextBoxInner;
        })

        local Box = Library:Create('TextBox', {
            BackgroundTransparency = 1;

            Position = UDim2.fromOffset(0, 0),
            Size = UDim2.fromScale(5, 1),

            Font = Library.Font;
            PlaceholderColor3 = Color3.fromRGB(190, 190, 190);
            PlaceholderText = Info.Placeholder or '';

            Text = Info.Default or '';
            TextColor3 = Library.FontColor;
            TextSize = Library.FontSize;
            TextStrokeTransparency = 0;
            TextXAlignment = Enum.TextXAlignment.Left;

            ZIndex = 7;
            Parent = Container;
        });

        Library:ApplyTextStroke(Box);
        function Textbox:SetValue(Text)
            if Info.MaxLength and #Text > Info.MaxLength then
                Text = Text:sub(1, Info.MaxLength);
            end;

            if Textbox.Numeric then
                if (not tonumber(Text)) and Text:len() > 0 then
                    Text = Textbox.Value
                end
            end

            Textbox.Value = Text;
            Box.Text = Text;

            Library:SafeCallback(Textbox.Callback, Textbox.Value);
            Library:SafeCallback(Textbox.Changed, Textbox.Value);
        end;

        if Textbox.Finished then
            Box.FocusLost:Connect(function(enter)
                if not enter then return end

                Textbox:SetValue(Box.Text);
                Library:AttemptSave();
            end)
        else
            Box:GetPropertyChangedSignal('Text'):Connect(function()
                Textbox:SetValue(Box.Text);
                Library:AttemptSave();
            end);
        end

        local function Update()
            local PADDING = 2
            local reveal = Container.AbsoluteSize.X

            if not Box:IsFocused() or Box.TextBounds.X <= reveal - 2 * PADDING then
                Box.Position = UDim2.new(0, PADDING, 0, 0)
            else
                local cursor = Box.CursorPosition
                if cursor ~= -1 then
                    local subtext = string.sub(Box.Text, 1, cursor-1)
                    local width = TextService:GetTextSize(subtext, Box.TextSize, Box.Font, Vector2.new(math.huge, math.huge)).X

                    local currentCursorPos = Box.Position.X.Offset + width

                    if currentCursorPos < PADDING then
                        Box.Position = UDim2.fromOffset(PADDING-width, 0)
                    elseif currentCursorPos > reveal - PADDING - 1 then
                        Box.Position = UDim2.fromOffset(reveal-width-PADDING-1, 0)
                    end
                end
            end
        end

        task.spawn(Update)

        Box:GetPropertyChangedSignal('Text'):Connect(Update)
        Box:GetPropertyChangedSignal('CursorPosition'):Connect(Update)
        Box.FocusLost:Connect(Update)
        Box.Focused:Connect(Update)

        Library:AddToRegistry(Box, {
            TextColor3 = 'FontColor';
        });

        function Textbox:OnChanged(Func)
            Textbox.Changed = Func;
            Func(Textbox.Value);
        end;

        Groupbox:AddBlank(5);
        Groupbox:Resize();

        Options[Idx] = Textbox;

        return Textbox;
    end;

    function Funcs:AddToggle(Idx, Info)
        assert(Info.Text, 'AddInput: Missing `Text` string.')

        local Toggle = {
            Value = Info.Default or false;
            Type = 'Toggle';

            Callback = Info.Callback or function(Value) end;
            Addons = {},
            Risky = Info.Risky,
        };
        local Groupbox = self;
        local Container = Groupbox.Container;

        local ToggleOuter = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            Size = UDim2.new(0, 13, 0, 13);
            ZIndex = 5;
            Parent = Container;
        });
        Library:AddToRegistry(ToggleOuter, {
            BorderColor3 = 'Black';
        });
        local ToggleInner = Library:Create('Frame', {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 6;
            Parent = ToggleOuter;
        });
        Library:AddToRegistry(ToggleInner, {
            BackgroundColor3 = 'MainColor';
            BorderColor3 = 'OutlineColor';
        });
        local ToggleLabel = Library:CreateLabel({
            Size = UDim2.new(0, 216, 1, 0);
            Position = UDim2.new(1, 6, 0, 0);
            TextSize = Library.FontSize;
            Text = Info.Text;
            TextXAlignment = Enum.TextXAlignment.Left;
            ZIndex = 6;
            Parent = ToggleInner;
        });
        Library:Create('UIListLayout', {
            Padding = UDim.new(0, 4);
            FillDirection = Enum.FillDirection.Horizontal;
            HorizontalAlignment = Enum.HorizontalAlignment.Right;
            SortOrder = Enum.SortOrder.LayoutOrder;
            Parent = ToggleLabel;
        });
        local ToggleRegion = Library:Create('Frame', {
            BackgroundTransparency = 1;
            Size = UDim2.new(0, 170, 1, 0);
            ZIndex = 8;
            Parent = ToggleOuter;
        });
        Library:OnHighlight(ToggleRegion, ToggleOuter,
            { BorderColor3 = 'AccentColor' },
            { BorderColor3 = 'Black' }
        );
        function Toggle:UpdateColors()
            Toggle:Display();
        end;
        if type(Info.Tooltip) == 'string' then
            Library:AddToolTip(Info.Tooltip, ToggleRegion)
        end

        function Toggle:Display()
            ToggleInner.BackgroundColor3 = Toggle.Value and Library.AccentColor or Library.MainColor;
            ToggleInner.BorderColor3 = Toggle.Value and Library.AccentColorDark or Library.OutlineColor;

            Library.RegistryMap[ToggleInner].Properties.BackgroundColor3 = Toggle.Value and 'AccentColor' or 'MainColor';
            Library.RegistryMap[ToggleInner].Properties.BorderColor3 = Toggle.Value and 'AccentColorDark' or 'OutlineColor';
        end;

        function Toggle:OnChanged(Func)
            Toggle.Changed = Func;
            Func(Toggle.Value);
        end;

        function Toggle:SetValue(Bool)
            Bool = (not not Bool);
            Toggle.Value = Bool;
            Toggle:Display();

            for _, Addon in next, Toggle.Addons do
                if Addon.Type == 'KeyPicker' and Addon.SyncToggleState then
                    Addon.Toggled = Bool
                    Addon:Update()
                end
            end

            Library:SafeCallback(Toggle.Callback, Toggle.Value);
            Library:SafeCallback(Toggle.Changed, Toggle.Value);
            Library:UpdateDependencyBoxes();
        end;
        ToggleRegion.InputBegan:Connect(function(Input)
            if (Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch) and not Library:MouseIsOverOpenedFrame() then
                Toggle:SetValue(not Toggle.Value)
                Library:AttemptSave();
            end;
        end);
        if Toggle.Risky then
            Library:RemoveFromRegistry(ToggleLabel)
            ToggleLabel.TextColor3 = Library.RiskColor
            Library:AddToRegistry(ToggleLabel, { TextColor3 = 'RiskColor' })
        end

        Toggle:Display();
        Groupbox:AddBlank(Info.BlankSize or 5 + 2);
        Groupbox:Resize();

        Toggle.TextLabel = ToggleLabel;
        Toggle.Container = Container;
        setmetatable(Toggle, BaseAddons);

        Toggles[Idx] = Toggle;

        Library:UpdateDependencyBoxes();

        return Toggle;
    end;

    function Funcs:AddSlider(Idx, Info)
        assert(Info.Default, 'AddSlider: Missing default value.');
        assert(Info.Text, 'AddSlider: Missing slider text.');
        assert(Info.Min, 'AddSlider: Missing minimum value.');
        assert(Info.Max, 'AddSlider: Missing maximum value.');
        assert(Info.Rounding, 'AddSlider: Missing rounding value.');
        local Slider = {
            Value = Info.Default;
            Min = Info.Min;
            Max = Info.Max;
            Rounding = Info.Rounding;
            MaxSize = 232;
            Type = 'Slider';
            Callback = Info.Callback or function(Value) end;
        };

        local Groupbox = self;
        local Container = Groupbox.Container;
        if not Info.Compact then
            Library:CreateLabel({
                Size = UDim2.new(1, 0, 0, 10);
                TextSize = Library.FontSize;
                Text = Info.Text;
                TextXAlignment = Enum.TextXAlignment.Left;
                TextYAlignment = Enum.TextYAlignment.Bottom;
                ZIndex = 5;
                Parent = Container;
            });
            Groupbox:AddBlank(3);
        end

        local SliderOuter = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            Size = UDim2.new(1, -4, 0, 13);
            ZIndex = 5;
            Parent = Container;
        });
        Library:AddToRegistry(SliderOuter, {
            BorderColor3 = 'Black';
        });
        local SliderInner = Library:Create('Frame', {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 6;
            Parent = SliderOuter;
        });
        Library:AddToRegistry(SliderInner, {
            BackgroundColor3 = 'MainColor';
            BorderColor3 = 'OutlineColor';
        });
        local Fill = Library:Create('Frame', {
            BackgroundColor3 = Library.AccentColor;
            BorderColor3 = Library.AccentColorDark;
            Size = UDim2.new(0, 0, 1, 0);
            ZIndex = 7;
            Parent = SliderInner;
        });
        Library:AddToRegistry(Fill, {
            BackgroundColor3 = 'AccentColor';
            BorderColor3 = 'AccentColorDark';
        });
        local HideBorderRight = Library:Create('Frame', {
            BackgroundColor3 = Library.AccentColor;
            BorderSizePixel = 0;
            Position = UDim2.new(1, 0, 0, 0);
            Size = UDim2.new(0, 1, 1, 0);
            ZIndex = 8;
            Parent = Fill;
        });

        Library:AddToRegistry(HideBorderRight, {
            BackgroundColor3 = 'AccentColor';
        });
        local DisplayLabel = Library:CreateLabel({
            Size = UDim2.new(1, 0, 1, 0);
            TextSize = Library.FontSize;
            Text = 'Infinite';
            ZIndex = 9;
            Parent = SliderInner;
        });
        Library:OnHighlight(SliderOuter, SliderOuter,
            { BorderColor3 = 'AccentColor' },
            { BorderColor3 = 'Black' }
        );
        if type(Info.Tooltip) == 'string' then
            Library:AddToolTip(Info.Tooltip, SliderOuter)
        end

        function Slider:UpdateColors()
            Fill.BackgroundColor3 = Library.AccentColor;
            Fill.BorderColor3 = Library.AccentColorDark;
        end;

        function Slider:Display()
            local Suffix = Info.Suffix or '';
            if Info.Compact then
                DisplayLabel.Text = Info.Text .. ': ' .. Slider.Value .. Suffix
            elseif Info.HideMax then
                DisplayLabel.Text = string.format('%s', Slider.Value .. Suffix)
            else
                DisplayLabel.Text = string.format('%s/%s', Slider.Value .. Suffix, Slider.Max .. Suffix);
            end

            local X = math.ceil(Library:MapValue(Slider.Value, Slider.Min, Slider.Max, 0, Slider.MaxSize));
            Fill.Size = UDim2.new(0, X, 1, 0);

            HideBorderRight.Visible = not (X == Slider.MaxSize or X == 0);
        end;
        function Slider:OnChanged(Func)
            Slider.Changed = Func;
            Func(Slider.Value);
        end;
        local function Round(Value)
            if Slider.Rounding == 0 then
                return math.floor(Value);
            end;


            return tonumber(string.format('%.' .. Slider.Rounding .. 'f', Value))
        end;
        function Slider:GetValueFromXOffset(X)
            return Round(Library:MapValue(X, 0, Slider.MaxSize, Slider.Min, Slider.Max));
        end;
        function Slider:SetValue(Str)
            local Num = tonumber(Str);
            if (not Num) then
                return;
            end;

            Num = math.clamp(Num, Slider.Min, Slider.Max);

            Slider.Value = Num;
            Slider:Display();

            Library:SafeCallback(Slider.Callback, Slider.Value);
            Library:SafeCallback(Slider.Changed, Slider.Value);
        end;
        SliderInner.InputBegan:Connect(function(Input)
            if (Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch) and not Library:MouseIsOverOpenedFrame() then
                
                local function UpdateSlider(PosX)
                    local gPos = Fill.AbsolutePosition.X
                    
                    local Diff = PosX - gPos
                    local nX = math.clamp(Diff, 0, Slider.MaxSize)

                    local nValue = Slider:GetValueFromXOffset(nX);
                    local OldValue = Slider.Value;
    
                    Slider.Value = nValue;

                    Slider:Display();

                    if nValue ~= OldValue then
                        Library:SafeCallback(Slider.Callback, Slider.Value);
                        Library:SafeCallback(Slider.Changed, Slider.Value);
                    end;
                end

                UpdateSlider(Input.Position.X)

                local ChangedConn = InputService.InputChanged:Connect(function(Change)
                    if Change.UserInputType == Enum.UserInputType.MouseMovement or Change == Input then
                        UpdateSlider(Change.Position.X)
                    end
                end)

                local EndedConn
                EndedConn = InputService.InputEnded:Connect(function(EndInput)
                    if EndInput == Input or EndInput.UserInputType == Enum.UserInputType.Touch then
                        ChangedConn:Disconnect()
                        EndedConn:Disconnect()
                        Library:AttemptSave()
                    end
                end)
            end;
        end);

        Slider:Display();
        Groupbox:AddBlank(Info.BlankSize or 6);
        Groupbox:Resize();

        Options[Idx] = Slider;

        return Slider;
    end;
    function Funcs:AddDropdown(Idx, Info)
        if Info.SpecialType == 'Player' then
            Info.Values = GetPlayersString();
            Info.AllowNull = true;
        elseif Info.SpecialType == 'Team' then
            Info.Values = GetTeamsString();
            Info.AllowNull = true;
        end;

        assert(Info.Values, 'AddDropdown: Missing dropdown value list.');
        assert(Info.AllowNull or Info.Default, 'AddDropdown: Missing default value. Pass `AllowNull` as true if this was intentional.')

        if (not Info.Text) then
            Info.Compact = true;
        end;

        local Dropdown = {
            Values = Info.Values;
            Value = Info.Multi and {};
            Multi = Info.Multi;
            Type = 'Dropdown';
            SpecialType = Info.SpecialType;
            Callback = Info.Callback or function(Value) end;
        };

        local Groupbox = self;
        local Container = Groupbox.Container;

        local RelativeOffset = 0;
        if not Info.Compact then
            local DropdownLabel = Library:CreateLabel({
                Size = UDim2.new(1, 0, 0, 10);
                TextSize = Library.FontSize;
                Text = Info.Text;
                TextXAlignment = Enum.TextXAlignment.Left;
                TextYAlignment = Enum.TextYAlignment.Bottom;
                ZIndex = 5;
                Parent = Container;
            });
            Groupbox:AddBlank(3);
        end

        for _, Element in next, Container:GetChildren() do
            if not Element:IsA('UIListLayout') then
                RelativeOffset = RelativeOffset + Element.Size.Y.Offset;
            end;
        end;

        local DropdownOuter = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            Size = UDim2.new(1, -4, 0, 20);
            ZIndex = 5;
            Parent = Container;
        });
        Library:AddToRegistry(DropdownOuter, {
            BorderColor3 = 'Black';
        });
        local DropdownInner = Library:Create('Frame', {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 6;
            Parent = DropdownOuter;
        });
        Library:AddToRegistry(DropdownInner, {
            BackgroundColor3 = 'MainColor';
            BorderColor3 = 'OutlineColor';
        });
        Library:Create('UIGradient', {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(212, 212, 212))
            });
            Rotation = 90;
            Parent = DropdownInner;
        });

        local DropdownArrow = Library:Create('ImageLabel', {
            AnchorPoint = Vector2.new(0, 0.5);
            BackgroundTransparency = 1;
            Position = UDim2.new(1, -16, 0.5, 0);
            Size = UDim2.new(0, 12, 0, 12);
            Image = 'http://www.roblox.com/asset/?id=6282522798';
            ZIndex = 8;
            Parent = DropdownInner;
        });
        local ItemList = Library:CreateLabel({
            Position = UDim2.new(0, 5, 0, 0);
            Size = UDim2.new(1, -5, 1, 0);
            TextSize = Library.FontSize;
            Text = '--';
            TextXAlignment = Enum.TextXAlignment.Left;
            TextWrapped = true;
            ZIndex = 7;
            Parent = DropdownInner;
        });
        Library:OnHighlight(DropdownOuter, DropdownOuter,
            { BorderColor3 = 'AccentColor' },
            { BorderColor3 = 'Black' }
        );
        if type(Info.Tooltip) == 'string' then
            Library:AddToolTip(Info.Tooltip, DropdownOuter)
        end

        local MAX_DROPDOWN_ITEMS = 8;
        local ListOuter = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            ZIndex = 20;
            Visible = false;
            Parent = ScreenGui;
        });
        local function RecalculateListPosition()
            ListOuter.Position = UDim2.fromOffset(DropdownOuter.AbsolutePosition.X, DropdownOuter.AbsolutePosition.Y + DropdownOuter.Size.Y.Offset + 1);
        end;

        local function RecalculateListSize(YSize)
            ListOuter.Size = UDim2.fromOffset(DropdownOuter.AbsoluteSize.X, YSize or (MAX_DROPDOWN_ITEMS * 20 + 2))
        end;
        RecalculateListPosition();
        RecalculateListSize();

        DropdownOuter:GetPropertyChangedSignal('AbsolutePosition'):Connect(RecalculateListPosition);

        local ListInner = Library:Create('Frame', {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            BorderSizePixel = 0;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 21;
            Parent = ListOuter;
        });
        Library:AddToRegistry(ListInner, {
            BackgroundColor3 = 'MainColor';
            BorderColor3 = 'OutlineColor';
        });
        local Scrolling = Library:Create('ScrollingFrame', {
            BackgroundTransparency = 1;
            BorderSizePixel = 0;
            CanvasSize = UDim2.new(0, 0, 0, 0);
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 21;
            Parent = ListInner;

            TopImage = 'rbxasset://textures/ui/Scroll/scroll-middle.png',
            BottomImage = 'rbxasset://textures/ui/Scroll/scroll-middle.png',

            ScrollBarThickness = 3,
            ScrollBarImageColor3 = Library.AccentColor,
        });
        Library:AddToRegistry(Scrolling, {
            ScrollBarImageColor3 = 'AccentColor'
        })

        Library:Create('UIListLayout', {
            Padding = UDim.new(0, 0);
            FillDirection = Enum.FillDirection.Vertical;
            SortOrder = Enum.SortOrder.LayoutOrder;
            Parent = Scrolling;
        });
        function Dropdown:Display()
            local Values = Dropdown.Values;
            local Str = '';

            if Info.Multi then
                for Idx, Value in next, Values do
                    if Dropdown.Value[Value] then
                        Str = Str .. Value .. ', ';
                    end;
                end;

                Str = Str:sub(1, #Str - 2);
            else
                Str = Dropdown.Value or '';
            end;

            ItemList.Text = (Str == '' and '--' or Str);
        end;
        function Dropdown:GetActiveValues()
            if Info.Multi then
                local T = {};
                for Value, Bool in next, Dropdown.Value do
                    table.insert(T, Value);
                end;

                return T;
            else
                return Dropdown.Value and 1 or 0;
            end;
        end;

        function Dropdown:BuildDropdownList()
            local Values = Dropdown.Values;
            local Buttons = {};

            for _, Element in next, Scrolling:GetChildren() do
                if not Element:IsA('UIListLayout') then
                    Element:Destroy();
                end;
            end;

            local Count = 0;

            for Idx, Value in next, Values do
                local Table = {};
                Count = Count + 1;

                local Button = Library:Create('Frame', {
                    BackgroundColor3 = Library.MainColor;
                    BorderColor3 = Library.OutlineColor;
                    BorderMode = Enum.BorderMode.Middle;
                    Size = UDim2.new(1, -1, 0, 20);
                    ZIndex = 23;
                    Active = true,
                    Parent = Scrolling;
                });
                Library:AddToRegistry(Button, {
                    BackgroundColor3 = 'MainColor';
                    BorderColor3 = 'OutlineColor';
                });
                local ButtonLabel = Library:CreateLabel({
                    Active = false;
                    Size = UDim2.new(1, -6, 1, 0);
                    Position = UDim2.new(0, 6, 0, 0);
                    TextSize = Library.FontSize;
                    Text = Value;
                    TextXAlignment = Enum.TextXAlignment.Left;
                    ZIndex = 25;
                    Parent = Button;
                });

                Library:OnHighlight(Button, Button,
                    { BorderColor3 = 'AccentColor', ZIndex = 24 },
                    { BorderColor3 = 'OutlineColor', ZIndex = 23 }
                );
                local Selected;

                if Info.Multi then
                    Selected = Dropdown.Value[Value];
                else
                    Selected = Dropdown.Value == Value;
                end;

                function Table:UpdateButton()
                    if Info.Multi then
                        Selected = Dropdown.Value[Value];
                    else
                        Selected = Dropdown.Value == Value;
                    end;

                    ButtonLabel.TextColor3 = Selected and Library.AccentColor or Library.FontColor;
                    Library.RegistryMap[ButtonLabel].Properties.TextColor3 = Selected and 'AccentColor' or 'FontColor';
                end;
                ButtonLabel.InputBegan:Connect(function(Input)
                    if (Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch) then
                        local Try = not Selected;

                        if Dropdown:GetActiveValues() == 1 and (not Try) and (not Info.AllowNull) then
                        else
                            if Info.Multi then
                                Selected = Try;

                                if Selected then
                                    Dropdown.Value[Value] = true;
                                else
                                    Dropdown.Value[Value] = nil;
                                end;
                            else
                                Selected = Try;

                                if Selected then
                                    Dropdown.Value = Value;
                                else
                                    Dropdown.Value = nil;
                                end;

                                for _, OtherButton in next, Buttons do
                                    OtherButton:UpdateButton();
                                end;
                            end;

                            Table:UpdateButton();
                            Dropdown:Display();

                            Library:SafeCallback(Dropdown.Callback, Dropdown.Value);
                            Library:SafeCallback(Dropdown.Changed, Dropdown.Value);

                            Library:AttemptSave();
                        end;
                    end;
                end);

                Table:UpdateButton();
                Dropdown:Display();

                Buttons[Button] = Table;
            end;
            Scrolling.CanvasSize = UDim2.fromOffset(0, (Count * 20) + 1);

            local Y = math.clamp(Count * 20, 0, MAX_DROPDOWN_ITEMS * 20) + 1;
            RecalculateListSize(Y);
        end;

        function Dropdown:SetValues(NewValues)
            if NewValues then
                Dropdown.Values = NewValues;
            end;

            Dropdown:BuildDropdownList();
        end;

        function Dropdown:OpenDropdown()
            ListOuter.Visible = true;
            Library.OpenedFrames[ListOuter] = true;
            DropdownArrow.Rotation = 180;
        end;

        function Dropdown:CloseDropdown()
            ListOuter.Visible = false;
            Library.OpenedFrames[ListOuter] = nil;
            DropdownArrow.Rotation = 0;
        end;

        function Dropdown:OnChanged(Func)
            Dropdown.Changed = Func;
            Func(Dropdown.Value);
        end;

        function Dropdown:SetValue(Val)
            if Dropdown.Multi then
                local nTable = {};
                for Value, Bool in next, Val do
                    if table.find(Dropdown.Values, Value) then
                        nTable[Value] = true
                    end;
                end;

                Dropdown.Value = nTable;
            else
                if (not Val) then
                    Dropdown.Value = nil;
                elseif table.find(Dropdown.Values, Val) then
                    Dropdown.Value = Val;
                end;
            end;

            Dropdown:BuildDropdownList();

            Library:SafeCallback(Dropdown.Callback, Dropdown.Value);
            Library:SafeCallback(Dropdown.Changed, Dropdown.Value);
        end;

        DropdownOuter.InputBegan:Connect(function(Input)
            if (Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch) and not Library:MouseIsOverOpenedFrame() then
                if ListOuter.Visible then
                    Dropdown:CloseDropdown();
                else
                    Dropdown:OpenDropdown();
                end;
            end;
        end);
        InputService.InputBegan:Connect(function(Input)
            if (Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch) then
                local AbsPos, AbsSize = ListOuter.AbsolutePosition, ListOuter.AbsoluteSize;

                if Mouse.X < AbsPos.X or Mouse.X > AbsPos.X + AbsSize.X
                    or Mouse.Y < (AbsPos.Y - 20 - 1) or Mouse.Y > AbsPos.Y + AbsSize.Y then

                    Dropdown:CloseDropdown();
                end;
            end;
        end);
        Dropdown:BuildDropdownList();
        Dropdown:Display();

        local Defaults = {}

        if type(Info.Default) == 'string' then
            local Idx = table.find(Dropdown.Values, Info.Default)
            if Idx then
                table.insert(Defaults, Idx)
            end
        elseif type(Info.Default) == 'table' then
            for _, Value in next, Info.Default do
                local Idx = table.find(Dropdown.Values, Value)
                if Idx then
                    table.insert(Defaults, Idx)
                end
            end
        elseif type(Info.Default) == 'number' and Dropdown.Values[Info.Default] ~= nil then
            table.insert(Defaults, Info.Default)
        end

        if next(Defaults) then
            for i = 1, #Defaults do
                local Index = Defaults[i]
                if Info.Multi then
                    Dropdown.Value[Dropdown.Values[Index]] = true
                else
                    Dropdown.Value = Dropdown.Values[Index];
                end

                if (not Info.Multi) then break end
            end

            Dropdown:BuildDropdownList();
            Dropdown:Display();
        end

        Groupbox:AddBlank(Info.BlankSize or 5);
        Groupbox:Resize();

        Options[Idx] = Dropdown;

        return Dropdown;
    end;
    function Funcs:AddDependencyBox()
        local Depbox = {
            Dependencies = {};
        };
        
        local Groupbox = self;
        local Container = Groupbox.Container;

        local Holder = Library:Create('Frame', {
            BackgroundTransparency = 1;
            Size = UDim2.new(1, 0, 0, 0);
            Visible = false;
            Parent = Container;
        });
        local Frame = Library:Create('Frame', {
            BackgroundTransparency = 1;
            Size = UDim2.new(1, 0, 1, 0);
            Visible = true;
            Parent = Holder;
        });
        local Layout = Library:Create('UIListLayout', {
            FillDirection = Enum.FillDirection.Vertical;
            SortOrder = Enum.SortOrder.LayoutOrder;
            Parent = Frame;
        });
        function Depbox:Resize()
            Holder.Size = UDim2.new(1, 0, 0, Layout.AbsoluteContentSize.Y);
            Groupbox:Resize();
        end;

        Layout:GetPropertyChangedSignal('AbsoluteContentSize'):Connect(function()
            Depbox:Resize();
        end);
        Holder:GetPropertyChangedSignal('Visible'):Connect(function()
            Depbox:Resize();
        end);
        function Depbox:Update()
            for _, Dependency in next, Depbox.Dependencies do
                local Elem = Dependency[1];
                local Value = Dependency[2];

                if Elem.Type == 'Toggle' and Elem.Value ~= Value then
                    Holder.Visible = false;
                    Depbox:Resize();
                    return;
                end;
            end;

            Holder.Visible = true;
            Depbox:Resize();
        end;

        function Depbox:SetupDependencies(Dependencies)
            for _, Dependency in next, Dependencies do
                assert(type(Dependency) == 'table', 'SetupDependencies: Dependency is not of type `table`.');
                assert(Dependency[1], 'SetupDependencies: Dependency is missing element argument.');
                assert(Dependency[2] ~= nil, 'SetupDependencies: Dependency is missing value argument.');
            end;

            Depbox.Dependencies = Dependencies;
            Depbox:Update();
        end;

        Depbox.Container = Frame;

        setmetatable(Depbox, BaseGroupbox);

        table.insert(Library.DependencyBoxes, Depbox);

        return Depbox;
    end;

    BaseGroupbox.__index = Funcs;
    BaseGroupbox.__namecall = function(Table, Key, ...)
        return Funcs[Key](...);
    end;
end;
do
    Library.NotificationArea = Library:Create('Frame', {
        BackgroundTransparency = 1;
        Position = UDim2.new(0, Library.NotifyConfig.PositionX, 0, Library.NotifyConfig.PositionY);
        Size = UDim2.new(0, 300, 1, -Library.NotifyConfig.PositionY);
        ZIndex = 100;
        Parent = ScreenGui;
    });
    Library.NotifLayout = Library:Create('UIListLayout', {
        Padding = UDim.new(0, 4);
        FillDirection = Enum.FillDirection.Vertical;
        SortOrder = Enum.SortOrder.LayoutOrder;
        Parent = Library.NotificationArea;
    });
    local function Library_UpdateNotifAlignment()
        local cfg = Library.NotifyConfig
        local area = Library.NotificationArea
        local layout = Library.NotifLayout

        -- ONLY offsets move the notification stack on screen.
        -- Appear From (Alignment) is animation-only and must not change this.
        local sx = math.clamp(tonumber(cfg.PosXScale) or 0, 0, 1)
        local sy = math.clamp(tonumber(cfg.PosYScale) or 0.05, 0, 1)

        area.AnchorPoint = Vector2.new(0, 0)
        area.Position = UDim2.new(sx, 0, sy, 0)
        area.Size = UDim2.new(0, 320, 1 - sy, 0)

        -- keep list top-left inside the area; animation handles direction per-notify
        layout.HorizontalAlignment = Enum.HorizontalAlignment.Left
        layout.VerticalAlignment = Enum.VerticalAlignment.Top
    end
    Library.UpdateNotifAlignment = Library_UpdateNotifAlignment
    Library_UpdateNotifAlignment()

    function Library:SetNotifyConfig(opts)
        opts = opts or {}
        local cfg = Library.NotifyConfig
        if opts.Alignment then cfg.Alignment = opts.Alignment end
        if opts.BarSide then cfg.BarSide = opts.BarSide end
        if opts.PosXScale ~= nil then cfg.PosXScale = opts.PosXScale end
        if opts.PosYScale ~= nil then cfg.PosYScale = opts.PosYScale end
        -- backward compat
        if opts.PositionX ~= nil then cfg.PosXScale = math.clamp((tonumber(opts.PositionX) or 0) / 100, 0, 1) end
        if opts.PositionY ~= nil then cfg.PosYScale = math.clamp((tonumber(opts.PositionY) or 0) / 100, 0, 1) end
        if opts.Transparency ~= nil then cfg.Transparency = math.clamp(tonumber(opts.Transparency) or 0, 0, 1) end
        for _, key in ipairs({'Font','FontSize','TextColor','MaxWidth','Duration'}) do
            if opts[key] ~= nil then cfg[key] = opts[key] end
        end
        Library_UpdateNotifAlignment()
    end


    local WatermarkOuter = Library:Create('Frame', {
        AnchorPoint = Vector2.new(0.5, 0);
        BorderColor3 = Color3.new(0, 0, 0);
        Position = UDim2.new(0.5, 0, 0, 8);
        Size = UDim2.new(0, 213, 0, 20);
        ZIndex = 200;
        Visible = false;
        Parent = ScreenGui;
    });

    local WatermarkInner = Library:Create('Frame', {
        BackgroundColor3 = Library.MainColor;
        BorderColor3 = Library.AccentColor;
        BorderMode = Enum.BorderMode.Inset;
        Size = UDim2.new(1, 0, 1, 0);
        ZIndex = 201;
        Parent = WatermarkOuter;
    });
    Library:AddToRegistry(WatermarkInner, {
        BorderColor3 = 'AccentColor';
    });
    local InnerFrame = Library:Create('Frame', {
        BackgroundColor3 = Color3.new(1, 1, 1);
        BorderSizePixel = 0;
        Position = UDim2.new(0, 1, 0, 1);
        Size = UDim2.new(1, -2, 1, -2);
        ZIndex = 202;
        Parent = WatermarkInner;
    });
    local Gradient = Library:Create('UIGradient', {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Library:GetDarkerColor(Library.MainColor)),
            ColorSequenceKeypoint.new(1, Library.MainColor),
        });
        Rotation = -90;
        Parent = InnerFrame;
    });
    Library:AddToRegistry(Gradient, {
        Color = function()
            return ColorSequence.new({
                ColorSequenceKeypoint.new(0, Library:GetDarkerColor(Library.MainColor)),
                ColorSequenceKeypoint.new(1, Library.MainColor),
            });
        end
    });
    local WatermarkLabel = Library:CreateLabel({
        Position = UDim2.new(0, 5, 0, 0);
        Size = UDim2.new(1, -4, 1, 0);
        TextSize = Library.FontSize;
        TextXAlignment = Enum.TextXAlignment.Left;
        ZIndex = 203;
        Parent = InnerFrame;
    });
    Library.Watermark = WatermarkOuter;
    Library.WatermarkText = WatermarkLabel;
    Library:MakeDraggable(Library.Watermark);

    local KeybindOuter = Library:Create('Frame', {
        AnchorPoint = Vector2.new(0, 0.5);
        BorderColor3 = Color3.new(0, 0, 0);
        Position = UDim2.new(0, 10, 0.5, 0);
        Size = UDim2.new(0, 210, 0, 20);
        Visible = true;
        ZIndex = 100;
        Parent = ScreenGui;
    });
    Library:ApplyGlow(KeybindOuter);

    local KeybindInner = Library:Create('Frame', {
        BackgroundColor3 = Library.KeybindConfig.BackgroundColor;
        BackgroundTransparency = Library.KeybindConfig.Transparency;
        BorderColor3 = Library.OutlineColor;
        BorderMode = Enum.BorderMode.Inset;
        Size = UDim2.new(1, 0, 1, 0);
        ZIndex = 101;
        Parent = KeybindOuter;
    });
    Library:AddToRegistry(KeybindInner, {
        BackgroundColor3 = 'MainColor';
        BorderColor3 = 'OutlineColor';
    }, true);
    local ColorFrame = Library:Create('Frame', {
        BackgroundColor3 = Library.AccentColor;
        BorderSizePixel = 0;
        Size = UDim2.new(1, 0, 0, 2);
        Position = UDim2.fromOffset(0, 1);
        ZIndex = 102;
        Parent = KeybindInner;
    });
    Library:AddToRegistry(ColorFrame, {
        BackgroundColor3 = 'AccentColor';
    }, true);
    local KeybindLabel = Library:CreateLabel({
        Size = UDim2.new(1, 0, 0, 24);
        Position = UDim2.fromOffset(0, 3),
        Font = Library.KeybindConfig.Font,
        TextSize = Library.KeybindConfig.HeaderFontSize,
        TextColor3 = Library.KeybindConfig.HeaderColor,
        TextXAlignment = Enum.TextXAlignment.Center,
        Text = 'KEYBINDS';
        ZIndex = 104;
        Parent = KeybindInner;
    });
    local KeybindContainer = Library:Create('Frame', {
        BackgroundTransparency = 1;
        Size = UDim2.new(1, 0, 1, -27);
        Position = UDim2.new(0, 0, 0, 27);
        ZIndex = 1;
        Parent = KeybindInner;
    });
    Library:Create('UIListLayout', {
        FillDirection = Enum.FillDirection.Vertical;
        SortOrder = Enum.SortOrder.LayoutOrder;
        Parent = KeybindContainer;
    });
    Library:Create('UIPadding', {
        PaddingLeft = UDim.new(0, 5),
        Parent = KeybindContainer,
    })

    Library.KeybindFrame = KeybindOuter;
    Library.KeybindInner = KeybindInner;
    Library.KeybindHeader = KeybindLabel;
    Library.KeybindContainer = KeybindContainer;
    KeybindOuter.Position = Library.KeybindConfig.Position;
    KeybindOuter.Size = UDim2.fromOffset(Library.KeybindConfig.Width, 27);
    Library:MakeDraggable(KeybindOuter);
end;


function Library:SetKeybindConfig(opts)
    opts = opts or {}
    local cfg = Library.KeybindConfig
    for key, value in pairs(opts) do
        if cfg[key] ~= nil then cfg[key] = value end
    end
    if type(cfg.Font) == "string" then
        local ok, f = pcall(function() return Enum.Font[cfg.Font] end)
        if ok and f then cfg.Font = f end
    end
    cfg.Transparency = math.clamp(tonumber(cfg.Transparency) or 0, 0, 1)
    cfg.FontSize = math.clamp(tonumber(cfg.FontSize) or 12, 8, 32)
    cfg.HeaderFontSize = math.clamp(tonumber(cfg.HeaderFontSize) or 17, 10, 40)
    if Library.KeybindFrame then
        Library.KeybindFrame.Visible = cfg.Visible ~= false
        Library.KeybindFrame.Position = cfg.Position or Library.KeybindFrame.Position
        Library.KeybindFrame.Size = UDim2.fromOffset(cfg.Width or 210, Library.KeybindFrame.Size.Y.Offset)
    end
    if Library.KeybindInner then
        Library.KeybindInner.BackgroundColor3 = cfg.BackgroundColor
        Library.KeybindInner.BackgroundTransparency = cfg.Transparency
    end
    if Library.KeybindHeader then
        Library.KeybindHeader.Font = cfg.Font
        Library.KeybindHeader.TextSize = cfg.HeaderFontSize
        Library.KeybindHeader.TextColor3 = cfg.HeaderColor
        Library.KeybindHeader.TextXAlignment = Enum.TextXAlignment.Center
        Library.KeybindHeader.Position = UDim2.fromOffset(0, 3)
        Library.KeybindHeader.Size = UDim2.new(1, 0, 0, 24)
    end
    if Library.KeybindContainer then
        for _, entry in ipairs(Library.KeybindContainer:GetChildren()) do
            for _, label in ipairs(entry:GetChildren()) do
                if label:IsA("TextLabel") then
                    label.Font = cfg.Font
                    label.TextSize = cfg.FontSize
                    label.TextColor3 = cfg.TextColor
                end
            end
        end
    end
    if Library.KeybindFrame then Library:RefreshKeybinds() end
end

function Library:SetFont(font, size)
    if typeof(font) == "EnumItem" then
        Library.Font = font
    elseif type(font) == "string" and font ~= "" then
        local ok, enumFont = pcall(function() return Enum.Font[font] end)
        if ok and enumFont then Library.Font = enumFont end
    end
    if type(size) == "number" then Library.FontSize = math.clamp(size, 8, 32) end
    for _, data in next, Library.Registry do
        local inst = data.Instance
        if inst and inst.Parent and (inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox")) then
            pcall(function() inst.Font = Library.Font end)
        end
    end
    if Library.ScreenGui then
        for _, inst in ipairs(Library.ScreenGui:GetDescendants()) do
            if inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox") then
                pcall(function() inst.Font = Library.Font end)
            end
        end
    end
    Library:SetKeybindConfig({ Font = Library.Font })
end

function Library:SetKeybindListVisible(visible)
    if Library.KeybindFrame then
        Library.KeybindFrame.Visible = visible and true or false
    end
end

function Library:SetKeybindTransparency(t)
    t = math.clamp(tonumber(t) or 0, 0, 1)
    Library.KeybindTransparency = t
    if Library.KeybindFrame then
        for _, d in ipairs(Library.KeybindFrame:GetDescendants()) do
            if d:IsA("Frame") and d.Name ~= "ColorFrame" then
                -- soft background fade
            end
        end
        local inner = Library.KeybindFrame:FindFirstChildOfClass("Frame")
        if inner then
            inner.BackgroundTransparency = t
        end
    end
end

function Library:SetKeybindMode(Mode)
    assert(Mode == 'All' or Mode == 'Active' or Mode == 'Toggled',
        "SetKeybindMode: Mode must be 'All', 'Active', or 'Toggled'")
    Library.KeybindMode = Mode
    Library:RefreshKeybinds()
end

function Library:RefreshKeybinds()
    for _, kp in ipairs(Library.KeyPickerList) do
        if not kp.NoUI then
            pcall(function() kp:Update() end)
        end
    end
end

function Library:SetWatermarkVisibility(Bool)
    Library.Watermark.Visible = Bool;
end;

function Library:SetWatermark(Text)
    local X, Y = Library:GetTextBounds(Text, Library.Font, Library.FontSize);
    local posY = Library.Watermark.Position.Y
    Library.Watermark.AnchorPoint = Vector2.new(0.5, 0)
    Library.Watermark.Size = UDim2.new(0, X + 15, 0, (Y * 1.5) + 3);
    Library.Watermark.Position = UDim2.new(0.5, 0, posY.Scale, posY.Offset)
    Library:SetWatermarkVisibility(true)

    Library.WatermarkText.Text = Text;
end;
function Library:Notify(Text, Time)
    -- Classic Linoria look. Position ONLY via NotificationArea (PosXScale/PosYScale).
    local cfg = Library.NotifyConfig
    local barSide = cfg.BarSide or 'Left'
    local appear = cfg.Alignment or 'Left'
    local trans = tonumber(cfg.Transparency) or 0

    local animDir = appear
    if appear == 'Both' then
        Library._NotifySideFlip = not Library._NotifySideFlip
        animDir = Library._NotifySideFlip and 'Right' or 'Left'
    end

    if Library.UpdateNotifAlignment then
        Library.UpdateNotifAlignment()
    end

    local font = cfg.Font or Library.Font
    local fontSize = tonumber(cfg.FontSize) or Library.FontSize or 14
    local maxWidth = math.clamp(tonumber(cfg.MaxWidth) or 320, 120, 600)
    local textBounds = game:GetService('TextService'):GetTextSize(tostring(Text), fontSize, font, Vector2.new(maxWidth - 20, 1000))
    local XSize = math.min(textBounds.X, maxWidth - 20)
    local YSize = math.max(textBounds.Y + 8, 20)

    local BAR = 3
    local PAD = 10 -- left+right text padding
    local finalWidth = math.min(maxWidth, math.ceil(XSize + PAD + 6))
    if barSide == 'Left' or barSide == 'Right' then
        finalWidth = finalWidth + BAR
    end

    local NotifyOuter = Library:Create('Frame', {
        BackgroundTransparency = 1;
        BorderSizePixel = 0;
        Size = UDim2.new(0, finalWidth, 0, YSize);
        ClipsDescendants = true;
        ZIndex = 100;
        Parent = Library.NotificationArea;
    });

    local Shell = Library:Create('Frame', {
        BackgroundTransparency = 1;
        BorderSizePixel = 0;
        Size = UDim2.new(0, finalWidth, 0, YSize);
        ZIndex = 100;
        Parent = NotifyOuter;
    });

    if animDir == 'Right' then
        Shell.Position = UDim2.new(0, finalWidth, 0, 0)
    elseif animDir == 'Center' then
        Shell.AnchorPoint = Vector2.new(0.5, 0)
        Shell.Position = UDim2.new(0.5, 0, 0, 0)
        Shell.Size = UDim2.new(0, 0, 0, YSize)
    else
        Shell.Size = UDim2.new(0, 0, 0, YSize)
        Shell.Position = UDim2.new(0, 0, 0, 0)
    end

    local NotifyInner = Library:Create('Frame', {
        BackgroundColor3 = Library.MainColor;
        BackgroundTransparency = trans;
        BorderColor3 = Library.OutlineColor;
        BorderMode = Enum.BorderMode.Inset;
        Size = UDim2.new(1, 0, 1, 0);
        ZIndex = 101;
        Parent = Shell;
    });
    Library:AddToRegistry(NotifyInner, {
        BackgroundColor3 = 'MainColor';
        BorderColor3 = 'OutlineColor';
    }, true);

    local InnerFrame = Library:Create('Frame', {
        BackgroundColor3 = Color3.new(1, 1, 1);
        BackgroundTransparency = math.clamp(trans + 0.05, 0, 1);
        BorderSizePixel = 0;
        Position = UDim2.new(0, 1, 0, 1);
        Size = UDim2.new(1, -2, 1, -2);
        ZIndex = 102;
        Parent = NotifyInner;
    });

    local Gradient = Library:Create('UIGradient', {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Library:GetDarkerColor(Library.MainColor)),
            ColorSequenceKeypoint.new(1, Library.MainColor),
        });
        Rotation = -90;
        Parent = InnerFrame;
    });
    Library:AddToRegistry(Gradient, {
        Color = function()
            return ColorSequence.new({
                ColorSequenceKeypoint.new(0, Library:GetDarkerColor(Library.MainColor)),
                ColorSequenceKeypoint.new(1, Library.MainColor),
            });
        end
    });

    local labelPadL = (barSide == 'Left') and (BAR + 4) or 5
    local labelPadR = (barSide == 'Right') and (BAR + 4) or 5

    local NotifyLabel = Library:CreateLabel({
        Position = UDim2.new(0, labelPadL, 0, 0);
        Size = UDim2.new(1, -(labelPadL + labelPadR), 1, 0);
        Font = font;
        TextColor3 = cfg.TextColor or Library.FontColor;
        TextWrapped = true;
        Text = tostring(Text);
        TextXAlignment = Enum.TextXAlignment.Left;
        TextYAlignment = Enum.TextYAlignment.Center;
        TextSize = fontSize;
        TextWrapped = false;
        TextTruncate = Enum.TextTruncate.None;
        ZIndex = 103;
        Parent = InnerFrame;
    });

    local AccentBar = Library:Create('Frame', {
        BackgroundColor3 = Library.AccentColor;
        BackgroundTransparency = trans * 0.4;
        BorderSizePixel = 0;
        ZIndex = 104;
        Parent = Shell;
    });
    if barSide == 'Left' then
        AccentBar.Position = UDim2.new(0, -1, 0, -1)
        AccentBar.Size = UDim2.new(0, BAR, 1, 2)
    elseif barSide == 'Right' then
        AccentBar.Position = UDim2.new(1, -BAR + 1, 0, -1)
        AccentBar.Size = UDim2.new(0, BAR, 1, 2)
    elseif barSide == 'Top' then
        AccentBar.Position = UDim2.new(0, -1, 0, -1)
        AccentBar.Size = UDim2.new(1, 2, 0, BAR)
    else
        AccentBar.Position = UDim2.new(0, -1, 1, -BAR + 1)
        AccentBar.Size = UDim2.new(1, 2, 0, BAR)
    end
    Library:AddToRegistry(AccentBar, { BackgroundColor3 = 'AccentColor' }, true);

    local ti = TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    if animDir == 'Right' then
        TweenService:Create(Shell, ti, { Position = UDim2.new(0, 0, 0, 0) }):Play()
    else
        TweenService:Create(Shell, ti, {
            Size = UDim2.new(0, finalWidth, 0, YSize),
            Position = (animDir == 'Center') and UDim2.new(0.5, 0, 0, 0) or UDim2.new(0, 0, 0, 0),
        }):Play()
    end

    task.spawn(function()
        task.wait(Time or cfg.Duration or 5)
        if animDir == 'Right' then
            TweenService:Create(Shell, ti, { Position = UDim2.new(0, finalWidth, 0, 0) }):Play()
        else
            TweenService:Create(Shell, ti, { Size = UDim2.new(0, 0, 0, YSize) }):Play()
        end
        task.wait(0.4)
        NotifyOuter:Destroy()
    end)
end


function Library:CreateWindow(...)
    local Arguments = { ... }
    local Config = { AnchorPoint = Vector2.zero }

    if type(...) == 'table' then
        Config = ...;
    else
        Config.Title = Arguments[1]
        Config.AutoShow = Arguments[2] or false;
    end

    if type(Config.Title) ~= 'string' then Config.Title = 'No title' end
    if type(Config.TabPadding) ~= 'number' then Config.TabPadding = 0 end
    if type(Config.MenuFadeTime) ~= 'number' then Config.MenuFadeTime = 0.2 end

    if typeof(Config.Size) ~= 'UDim2' then Config.Size = UDim2.fromOffset(550, 600) end
    if typeof(Config.Position) ~= 'UDim2' then Config.Position = UDim2.fromOffset(175, 50) end

    if InputService.TouchEnabled then
        local vp = workspace.CurrentCamera.ViewportSize
        local maxWidth = math.min(Config.Size.X.Offset, vp.X - 20)
      
        local maxHeight = math.min(Config.Size.Y.Offset, vp.Y - 60)
        Config.Size = UDim2.fromOffset(maxWidth, maxHeight)
    end

    if Config.Center then
        Config.AnchorPoint = Vector2.new(0.5, 0.5)
        Config.Position = UDim2.fromScale(0.5, 0.5)
    end

    if Config.WireframeDrag ~= nil then
        Library.WireframeDrag = Config.WireframeDrag
    end

    local Window = {
        Tabs = {};
    };

    local Outer = Library:Create('Frame', {
        AnchorPoint = Config.AnchorPoint,
        BackgroundTransparency = 1,
        BorderSizePixel = 0;
        Position = Config.Position,
        Size = Config.Size,
        Visible = false;
        ZIndex = 1;
        Parent = ScreenGui;
    });
    Library:MakeDraggable(Outer, 25, true);

    -- Soft accent glow (like UE / screenshot): outer haze + thin stroke
    local GlowPad = Library:Create('Frame', {
        Name = 'GlowPad';
        AnchorPoint = Vector2.new(0.5, 0.5);
        Position = UDim2.new(0.5, 0, 0.5, 0);
        Size = UDim2.new(1, 10, 1, 10);
        BackgroundColor3 = Library.AccentColor;
        BackgroundTransparency = 0.82;
        BorderSizePixel = 0;
        ZIndex = 0;
        Parent = Outer;
    });
    Library:AddToRegistry(GlowPad, { BackgroundColor3 = 'AccentColor' })
    Library.GlowPad = GlowPad

    local WindowGlow = Instance.new('UIStroke')
    WindowGlow.Name = 'WindowGlow'
    WindowGlow.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    WindowGlow.LineJoinMode = Enum.LineJoinMode.Round
    WindowGlow.Thickness = Library.MenuGlowThickness or 1.5
    WindowGlow.Transparency = Library.MenuGlowTransparency or 0.45
    WindowGlow.Color = Library.AccentColor
    WindowGlow.Enabled = Library.MenuGlowEnabled ~= false
    WindowGlow.Parent = Outer
    Library.WindowGlow = WindowGlow
    Library:AddToRegistry(WindowGlow, { Color = 'AccentColor' })
    Library:ApplyGlow(Inner)

    local InnerGlow = Instance.new('UIStroke')
    InnerGlow.Name = 'InnerGlow'
    InnerGlow.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    InnerGlow.Thickness = 1
    InnerGlow.Transparency = 0.7
    InnerGlow.Color = Library.AccentColor
    InnerGlow.Parent = Outer
    Library:AddToRegistry(InnerGlow, { Color = 'AccentColor' })
    Library.InnerGlow = InnerGlow

    if Config.Resizable then
        Library:MakeResizable(Outer, Config.MinSize, Config.MaxSize)
    end

    local Inner = Library:Create('Frame', {
        Name = "Inner",
        BackgroundColor3 = Library.MainColor;
        BorderColor3 = Library.OutlineColor;
        BorderMode = Enum.BorderMode.Inset;
        Position = UDim2.new(0, 1, 0, 1);
        Size = UDim2.new(1, -2, 1, -2);
        ZIndex = 1;
        Parent = Outer;
    });
    Library:AddToRegistry(Inner, {
        BackgroundColor3 = 'MainColor';
        BorderColor3 = 'OutlineColor';
    });
    local WindowLabel = Library:CreateLabel({
        Position = UDim2.new(0, 0, 0, 0);
        Size = UDim2.new(1, 0, 0, 25);
        Text = Config.Title or '';
        RichText = true; 
        TextXAlignment = Enum.TextXAlignment.Center;
        ZIndex = 1;
        Parent = Inner;
    });
    local MapNameLabel = Library:CreateLabel({
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -7, 0, 0),
        Size = UDim2.new(0, 0, 0, 25),
        Text = 'Loading...',
        TextColor3 = Library.AccentColor,
        TextXAlignment = Enum.TextXAlignment.Right,
        ZIndex = 1,
        Parent = Inner;
    });
    Library:AddToRegistry(MapNameLabel, {
        TextColor3 = 'AccentColor';
    });
    task.spawn(function()
        local success, info = pcall(function()
            return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId)
        end)
        if success and info and info.Name then
            MapNameLabel.Text = info.Name
        else
            MapNameLabel.Text = game.Name or "Unknown Map"
        end
    end)


    local TabBarOuter = Library:Create('Frame', {
        BackgroundColor3 = Library.BackgroundColor;
        BorderColor3 = Library.OutlineColor;
        Position = UDim2.new(0, 8, 0, 25);
        Size = UDim2.new(1, -16, 0, 29);
        ZIndex = 1;
        Parent = Inner;
    });
    Library:AddToRegistry(TabBarOuter, {
        BackgroundColor3 = 'BackgroundColor';
        BorderColor3 = 'OutlineColor';
    });
    local TabBarInner = Library:Create('Frame', {
        BackgroundColor3 = Library.BackgroundColor;
        BorderColor3 = Color3.new(0, 0, 0);
        BorderMode = Enum.BorderMode.Inset;
        Size = UDim2.new(1, 0, 1, 0);
        ZIndex = 1;
        Parent = TabBarOuter;
    });
    Library:AddToRegistry(TabBarInner, {
        BackgroundColor3 = 'BackgroundColor';
    });
    -- Segmented tab strip: full-height buttons, centered as one compact group.
    local TabArea = Library:Create('Frame', {
        BackgroundTransparency = 1;
        Position = UDim2.new(0, 1, 0, 1);
        Size = UDim2.new(1, -2, 1, -2);
        ZIndex = 1;
        Parent = TabBarInner;
    });
    local TabListLayout = Library:Create('UIListLayout', {
        Padding = UDim.new(0, math.max(0, Config.TabPadding));
        FillDirection = Enum.FillDirection.Horizontal;
        HorizontalAlignment = Enum.HorizontalAlignment.Center;
        VerticalAlignment = Enum.VerticalAlignment.Center;
        SortOrder = Enum.SortOrder.LayoutOrder;
        Parent = TabArea;
    });
    local MainSectionOuter = Library:Create('Frame', {
        BackgroundColor3 = Library.BackgroundColor;
        BorderColor3 = Library.OutlineColor;
        Position = UDim2.new(0, 8, 0, 58);
        Size = UDim2.new(1, -16, 1, -66);
        ZIndex = 1;
        Parent = Inner;
    });
    Library:AddToRegistry(MainSectionOuter, {
        BackgroundColor3 = 'BackgroundColor';
        BorderColor3 = 'OutlineColor';
    });
    local MainSectionInner = Library:Create('Frame', {
        BackgroundColor3 = Library.BackgroundColor;
        BorderColor3 = Color3.new(0, 0, 0);
        BorderMode = Enum.BorderMode.Inset;
        Position = UDim2.new(0, 0, 0, 0);
        Size = UDim2.new(1, 0, 1, 0);
        ZIndex = 1;
        Parent = MainSectionOuter;
    });
    Library:AddToRegistry(MainSectionInner, {
        BackgroundColor3 = 'BackgroundColor';
    });
    local TabContainer = Library:Create('Frame', {
        BackgroundColor3 = Library.MainColor;
        BorderColor3 = Library.OutlineColor;
        Position = UDim2.new(0, 8, 0, 8);
        Size = UDim2.new(1, -16, 1, -16);
        ZIndex = 2;
        Parent = MainSectionInner;
    });
    Library:AddToRegistry(TabContainer, {
        BackgroundColor3 = 'MainColor';
        BorderColor3 = 'OutlineColor';
    });

    -- Menu logo background (tinted by AccentColor)
    TabContainer.BackgroundTransparency = 1
    TabContainer.BorderSizePixel = 0

    local LogoBg = Library:Create('ImageLabel', {
        Name = 'MenuLogo';
        BackgroundTransparency = 1;
        ImageTransparency = 0.65;
        ScaleType = Enum.ScaleType.Fit;
        AnchorPoint = Vector2.new(0.5, 0.5);
        Position = UDim2.new(0.5, 0, 0.5, 0);
        Size = UDim2.new(0.7, 0, 0.7, 0);
        ZIndex = 1;
        ImageColor3 = Library.AccentColor;
        Image = '';
        Parent = MainSectionInner;
    });
    Library.MenuLogo = LogoBg;
    Library:AddToRegistry(LogoBg, {
        ImageColor3 = 'AccentColor';
    });

    task.spawn(function()
        local function apply(id)
            if type(id) == 'string' and #id > 0 then
                LogoBg.Image = id
                return true
            end
            return false
        end

        local function fromBinary(bin)
            if type(bin) ~= 'string' or #bin < 100 then return false end
            if not (writefile and getcustomasset) then return false end
            local ok, asset = pcall(function()
                writefile('UEL_MenuLogo.png', bin)
                return getcustomasset('UEL_MenuLogo.png')
            end)
            return ok and apply(asset)
        end

        -- 1) decode embedded
        local okDec, bin = pcall(function()
            return Library:_DecodeLogo()
        end)
        if okDec and fromBinary(bin) then return end

        -- 2) http url
        local url = Library.LogoUrl
        if type(url) == 'string' and #url > 8 then
            local ok, data = pcall(function()
                return game:HttpGet(url)
            end)
            if ok and fromBinary(data) then return end
        end

        -- 3) cached file
        if isfile and getcustomasset and isfile('UEL_MenuLogo.png') then
            pcall(function()
                apply(getcustomasset('UEL_MenuLogo.png'))
            end)
        end
    end)

    function Window:SetWindowTitle(Title)
        WindowLabel.Text = Title;
    end;
    function Window:AddTab(Name)
        local Tab = {
            Groupboxes = {};
            Tabboxes = {};
        };

        local TabButtonWidth = Library:GetTextBounds(Name, Library.Font, Library.FontSize + 2);
        local TabButton = Library:Create('Frame', {
            Name = 'TabButton_' .. tostring(Name);
            BackgroundColor3 = Library.BackgroundColor;
            BorderColor3 = Library.OutlineColor;
            BorderSizePixel = 1;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(0, TabButtonWidth + 20, 1, 0);
            ZIndex = 2;
            Parent = TabArea;
        });
        Library:AddToRegistry(TabButton, {
            BackgroundColor3 = 'BackgroundColor';
            BorderColor3 = 'OutlineColor';
        });
        local TabButtonLabel = Library:CreateLabel({
            Position = UDim2.new(0, 2, 0, 0);
            Size = UDim2.new(1, -4, 1, 0);
            Text = Name;
            TextXAlignment = Enum.TextXAlignment.Center;
            ZIndex = 3;
            Parent = TabButton;
        });
        local Blocker = Library:Create('Frame', {
            BackgroundTransparency = 1;
            Size = UDim2.new(0, 0, 0, 0);
            Visible = false;
            Parent = TabButton;
        });
        local TabFrame = Library:Create('Frame', {
            Name = 'TabFrame';
            BackgroundTransparency = 1;
            Position = UDim2.new(0, 0, 0, 0);
            Size = UDim2.new(1, 0, 1, 0);
            Visible = false;
            ZIndex = 2;
            Parent = TabContainer;
        });
        local LeftSide = Library:Create('ScrollingFrame', {
            BackgroundTransparency = 1;
            BorderSizePixel = 0;
            Position = UDim2.new(0, 8 - 1, 0, 8 - 1);
            Size = UDim2.new(0.5, -12 + 2, 1, -16);
            CanvasSize = UDim2.new(0, 0, 0, 0);
            BottomImage = '';
            TopImage = '';
            ScrollBarThickness = 0;
            ZIndex = 2;
            Parent = TabFrame;
        });
        local RightSide = Library:Create('ScrollingFrame', {
            BackgroundTransparency = 1;
            BorderSizePixel = 0;
            Position = UDim2.new(0.5, 4 + 1, 0, 8 - 1);
            Size = UDim2.new(0.5, -12 + 2, 1, -16);
            CanvasSize = UDim2.new(0, 0, 0, 0);
            BottomImage = '';
            TopImage = '';
            ScrollBarThickness = 0;
            ZIndex = 2;
            Parent = TabFrame;
        });
        Library:Create('UIListLayout', {
            Padding = UDim.new(0, 8);
            FillDirection = Enum.FillDirection.Vertical;
            SortOrder = Enum.SortOrder.LayoutOrder;
            HorizontalAlignment = Enum.HorizontalAlignment.Center;
            Parent = LeftSide;
        });
        Library:Create('UIListLayout', {
            Padding = UDim.new(0, 8);
            FillDirection = Enum.FillDirection.Vertical;
            SortOrder = Enum.SortOrder.LayoutOrder;
            HorizontalAlignment = Enum.HorizontalAlignment.Center;
            Parent = RightSide;
        });
        for _, Side in next, { LeftSide, RightSide } do
            Side:WaitForChild('UIListLayout'):GetPropertyChangedSignal('AbsoluteContentSize'):Connect(function()
                Side.CanvasSize = UDim2.fromOffset(0, Side.UIListLayout.AbsoluteContentSize.Y);
            end);
        end;

        function Tab:ShowTab()
            for _, Other in next, Window.Tabs do
                if Other ~= Tab then
                    Other:HideTab();
                end
            end;

            Blocker.BackgroundTransparency = 0;
            TabButton.BackgroundColor3 = Library.MainColor;
            Library.RegistryMap[TabButton].Properties.BackgroundColor3 = 'MainColor';
            TabFrame.Visible = true;
        end;
        function Tab:HideTab()
            Blocker.BackgroundTransparency = 1;
            TabButton.BackgroundColor3 = Library.BackgroundColor;
            Library.RegistryMap[TabButton].Properties.BackgroundColor3 = 'BackgroundColor';
            TabFrame.Visible = false;
        end;
        function Tab:SetLayoutOrder(Position)
            TabButton.LayoutOrder = Position;
            TabListLayout:ApplyLayout();
        end;
        function Tab:AddGroupbox(Info)
            local Groupbox = {};
            local BoxOuter = Library:Create('Frame', {
                BackgroundColor3 = Library.BackgroundColor;
                BorderColor3 = Library.OutlineColor;
                BorderMode = Enum.BorderMode.Inset;
                Size = UDim2.new(1, 0, 0, 507 + 2);
                ZIndex = 2;
                Parent = Info.Side == 1 and LeftSide or RightSide;
            });
            Library:AddToRegistry(BoxOuter, {
                BackgroundColor3 = 'BackgroundColor';
                BorderColor3 = 'OutlineColor';
            });
            local BoxInner = Library:Create('Frame', {
                BackgroundColor3 = Library.BackgroundColor;
                BorderColor3 = Color3.new(0, 0, 0);
                Size = UDim2.new(1, -2, 1, -2);
                Position = UDim2.new(0, 1, 0, 1);
                ZIndex = 4;
                Parent = BoxOuter;
            });
            Library:AddToRegistry(BoxInner, {
                BackgroundColor3 = 'BackgroundColor';
            });
            local Highlight = Library:Create('Frame', {
                BackgroundColor3 = Library.AccentColor;
                BorderSizePixel = 0;
                Size = UDim2.new(1, 0, 0, 2);
                ZIndex = 5;
                Parent = BoxInner;
            });
            Library:AddToRegistry(Highlight, {
                BackgroundColor3 = 'AccentColor';
            });
            local GroupboxLabel = Library:CreateLabel({
                Size = UDim2.new(1, 0, 0, 18);
                Position = UDim2.new(0, 4, 0, 2);
                TextSize = Library.FontSize;
                Text = Info.Name;
                TextXAlignment = Enum.TextXAlignment.Left;
                ZIndex = 5;
                Parent = BoxInner;
            });
            local Container = Library:Create('Frame', {
                BackgroundTransparency = 1;
                Position = UDim2.new(0, 4, 0, 20);
                Size = UDim2.new(1, -4, 1, -20);
                ZIndex = 1;
                Parent = BoxInner;
            });
            Library:Create('UIListLayout', {
                FillDirection = Enum.FillDirection.Vertical;
                SortOrder = Enum.SortOrder.LayoutOrder;
                Parent = Container;
            });
            function Groupbox:Resize()
                local Size = 0;
                for _, Element in next, Groupbox.Container:GetChildren() do
                    if (not Element:IsA('UIListLayout')) and Element.Visible then
                        Size = Size + Element.Size.Y.Offset;
                    end;
                end;

                BoxOuter.Size = UDim2.new(1, 0, 0, 20 + Size + 2 + 2);
            end;

            Groupbox.Container = Container;
            setmetatable(Groupbox, BaseGroupbox);
            Groupbox:AddBlank(3);
            Groupbox:Resize();

            Tab.Groupboxes[Info.Name] = Groupbox;

            return Groupbox;
        end;

        function Tab:AddLeftGroupbox(Name)
            return Tab:AddGroupbox({ Side = 1; Name = Name; });
        end;

        function Tab:AddRightGroupbox(Name)
            return Tab:AddGroupbox({ Side = 2; Name = Name; });
        end;

        function Tab:AddTabbox(Info)
            local Tabbox = {
                Tabs = {};
            };

            local BoxOuter = Library:Create('Frame', {
                BackgroundColor3 = Library.BackgroundColor;
                BorderColor3 = Library.OutlineColor;
                BorderMode = Enum.BorderMode.Inset;
                Size = UDim2.new(1, 0, 0, 0);
                ZIndex = 2;
                Parent = Info.Side == 1 and LeftSide or RightSide;
            });
            Library:AddToRegistry(BoxOuter, {
                BackgroundColor3 = 'BackgroundColor';
                BorderColor3 = 'OutlineColor';
            });
            local BoxInner = Library:Create('Frame', {
                BackgroundColor3 = Library.BackgroundColor;
                BorderColor3 = Color3.new(0, 0, 0);
                Size = UDim2.new(1, -2, 1, -2);
                Position = UDim2.new(0, 1, 0, 1);
                ZIndex = 4;
                Parent = BoxOuter;
            });
            Library:AddToRegistry(BoxInner, {
                BackgroundColor3 = 'BackgroundColor';
            });
            local TabboxButtons = Library:Create('Frame', {
                BackgroundTransparency = 1;
                Position = UDim2.new(0, 0, 0, 1);
                Size = UDim2.new(1, 0, 0, 18);
                ZIndex = 5;
                Parent = BoxInner;
            });
            Library:Create('UIListLayout', {
                FillDirection = Enum.FillDirection.Horizontal;
                HorizontalAlignment = Enum.HorizontalAlignment.Left;
                SortOrder = Enum.SortOrder.LayoutOrder;
                Parent = TabboxButtons;
            });
            function Tabbox:AddTab(Name)
                local Tab = {};
                local Button = Library:Create('Frame', {
                    BackgroundColor3 = Library.MainColor;
                    BorderColor3 = Color3.new(0, 0, 0);
                    Size = UDim2.new(0.5, 0, 1, 0);
                    ZIndex = 6;
                    Parent = TabboxButtons;
                });
                Library:AddToRegistry(Button, {
                    BackgroundColor3 = 'MainColor';
                });
                local TabHighlight = Library:Create('Frame', {
                    BackgroundColor3 = Library.AccentColor;
                    BorderSizePixel = 0;
                    Size = UDim2.new(1, 0, 0, 2);
                    Visible = false;
                    ZIndex = 10;
                    Parent = Button;
                });
                Library:AddToRegistry(TabHighlight, {
                    BackgroundColor3 = 'AccentColor';
                });
                local ButtonLabel = Library:CreateLabel({
                    Size = UDim2.new(1, 0, 1, 0);
                    TextSize = Library.FontSize;
                    Text = Name;
                    TextXAlignment = Enum.TextXAlignment.Center;
                    ZIndex = 7;
                    Parent = Button;
                });
                local Block = Library:Create('Frame', {
                    BackgroundColor3 = Library.BackgroundColor;
                    BorderSizePixel = 0;
                    Position = UDim2.new(0, 0, 1, 0);
                    Size = UDim2.new(1, 0, 0, 1);
                    Visible = false;
                    ZIndex = 9;
                    Parent = Button;
                });
                Library:AddToRegistry(Block, {
                    BackgroundColor3 = 'BackgroundColor';
                });
                local Container = Library:Create('Frame', {
                    BackgroundTransparency = 1;
                    Position = UDim2.new(0, 4, 0, 20);
                    Size = UDim2.new(1, -4, 1, -20);
                    ZIndex = 1;
                    Visible = false;
                    Parent = BoxInner;
                });
                Library:Create('UIListLayout', {
                    FillDirection = Enum.FillDirection.Vertical;
                    SortOrder = Enum.SortOrder.LayoutOrder;
                    Parent = Container;
                });
                function Tab:Show()
                    for _, Tab in next, Tabbox.Tabs do
                        Tab:Hide();
                    end;

                    Container.Visible = true;
                    Block.Visible = true;
                    TabHighlight.Visible = true;

                    Button.BackgroundColor3 = Library.BackgroundColor;
                    Library.RegistryMap[Button].Properties.BackgroundColor3 = 'BackgroundColor';

                    Tab:Resize();
                end;
                function Tab:Hide()
                    Container.Visible = false;
                    Block.Visible = false;
                    TabHighlight.Visible = false;

                    Button.BackgroundColor3 = Library.MainColor;
                    Library.RegistryMap[Button].Properties.BackgroundColor3 = 'MainColor';
                end;
                function Tab:Resize()
                    local TabCount = 0;
                    for _, Tab in next, Tabbox.Tabs do
                        TabCount = TabCount + 1;
                    end;

                    for _, Button in next, TabboxButtons:GetChildren() do
                        if not Button:IsA('UIListLayout') then
                            Button.Size = UDim2.new(1 / TabCount, 0, 1, 0);
                        end;
                    end;

                    if (not Container.Visible) then
                        return;
                    end;

                    local Size = 0;

                    for _, Element in next, Tab.Container:GetChildren() do
                        if (not Element:IsA('UIListLayout')) and Element.Visible then
                            Size = Size + Element.Size.Y.Offset;
                        end;
                    end;

                    BoxOuter.Size = UDim2.new(1, 0, 0, 20 + Size + 2 + 2);
                end;
                Button.InputBegan:Connect(function(Input)
                    if (Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch) and not Library:MouseIsOverOpenedFrame() then
                        Tab:Show();
                        Tab:Resize();
                    end;
                end);

                Tab.Container = Container;
                Tabbox.Tabs[Name] = Tab;

                setmetatable(Tab, BaseGroupbox);

                Tab:AddBlank(3);
                Tab:Resize();

                if #TabboxButtons:GetChildren() == 2 then
                    Tab:Show();
                end;

                return Tab;
            end;

            Tab.Tabboxes[Info.Name or ''] = Tabbox;

            return Tabbox;
        end;
        function Tab:AddLeftTabbox(Name)
            return Tab:AddTabbox({ Name = Name, Side = 1; });
        end;

        function Tab:AddRightTabbox(Name)
            return Tab:AddTabbox({ Name = Name, Side = 2; });
        end;

        TabButton.InputBegan:Connect(function(Input)
            if (Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch) then
                Tab:ShowTab();
            end;
        end);
        if #TabContainer:GetChildren() == 1 then
            Tab:ShowTab();
        end;
        Window.Tabs[Name] = Tab;
        return Tab;
    end;

    local ModalElement = Library:Create('TextButton', {
        BackgroundTransparency = 1;
        Size = UDim2.new(0, 0, 0, 0);
        Visible = true;
        Text = '';
        Modal = false;
        Parent = ScreenGui;
    });
    function Library:Toggle()
        Library.Toggled = not Library.Toggled;
        ModalElement.Modal = Library.Toggled;
        local fadeTime = Config.MenuFadeTime or 0.2

        if Library.Toggled then
            Outer.Visible = true
            -- fade in: start transparent
            Inner.BackgroundTransparency = 1
            if WindowGlow then WindowGlow.Transparency = 1 end
            pcall(function()
                TweenService:Create(Inner, TweenInfo.new(fadeTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                    BackgroundTransparency = 0
                }):Play()
            end)
            if WindowGlow and Library.MenuGlowEnabled ~= false then
                pcall(function()
                    TweenService:Create(WindowGlow, TweenInfo.new(fadeTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                        Transparency = Library.MenuGlowTransparency or 0.35
                    }):Play()
                end)
            end
            task.spawn(function()
                local State = InputService.MouseIconEnabled;

                local Cursor = Drawing.new('Triangle');
                Cursor.Thickness = 1;
                Cursor.Filled = true;
                Cursor.Visible = true;

                local CursorOutline = Drawing.new('Triangle');
                CursorOutline.Thickness = 1;
                CursorOutline.Filled = false;
                CursorOutline.Color = Color3.new(0, 0, 0);
                CursorOutline.Visible = true;

                while Library.Toggled and ScreenGui.Parent do
                    InputService.MouseIconEnabled = false;

                    local mPos = InputService:GetMouseLocation();

                    Cursor.Color = Library.AccentColor;

                    Cursor.PointA = Vector2.new(mPos.X, mPos.Y);
                    Cursor.PointB = Vector2.new(mPos.X + 16, mPos.Y + 6);
                    Cursor.PointC = Vector2.new(mPos.X + 6, mPos.Y + 16);
                    CursorOutline.PointA = Cursor.PointA;
                    CursorOutline.PointB = Cursor.PointB;
                    CursorOutline.PointC = Cursor.PointC;

                    RenderStepped:Wait();
                end;

                InputService.MouseIconEnabled = State;

                Cursor:Remove();
                CursorOutline:Remove();
            end);
        end;
        if not Library.Toggled then
            -- fade out then hide
            local fadeTime = Config.MenuFadeTime or 0.2
            pcall(function()
                TweenService:Create(Inner, TweenInfo.new(fadeTime, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
                    BackgroundTransparency = 1
                }):Play()
            end)
            if WindowGlow then
                pcall(function()
                    TweenService:Create(WindowGlow, TweenInfo.new(fadeTime, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
                        Transparency = 1
                    }):Play()
                end)
            end
            task.delay(fadeTime, function()
                if not Library.Toggled then
                    Outer.Visible = false
                    Inner.BackgroundTransparency = 0
                end
            end)
        end

        if Library.UseBlur then
            if Library.Toggled then
                Library.BlurEffect.Enabled = true
                Library.BlurEffect.Size = Library.BlurSize
            else
                Library.BlurEffect.Size = 0
                Library.BlurEffect.Enabled = false
            end
        else
            Library.BlurEffect.Size = 0
            Library.BlurEffect.Enabled = false
        end
    end

    Library:GiveSignal(InputService.InputBegan:Connect(function(Input, Processed)
        if type(Library.ToggleKeybind) == 'table' and Library.ToggleKeybind.Type == 'KeyPicker' then
            if Input.UserInputType == Enum.UserInputType.Keyboard and Input.KeyCode.Name == Library.ToggleKeybind.Value then
                task.spawn(Library.Toggle)
            end
        elseif type(Library.ToggleKeybind) == 'string' then
            if Input.UserInputType == Enum.UserInputType.Keyboard and Input.KeyCode.Name == Library.ToggleKeybind then
                task.spawn(Library.Toggle)
            end
        elseif Input.KeyCode == Enum.KeyCode.RightControl or (Input.KeyCode == Enum.KeyCode.RightShift and (not Processed)) then
            task.spawn(Library.Toggle)
        end
    end))

    if Config.AutoShow then task.spawn(Library.Toggle) end

    Window.Holder = Outer;
    return Window;
end;

local function OnPlayerChange()
    local PlayerList = GetPlayersString();
    for _, Value in next, Options do
        if Value.Type == 'Dropdown' and Value.SpecialType == 'Player' then
            Value:SetValues(PlayerList);
        end;
    end;
end;

Players.PlayerAdded:Connect(OnPlayerChange);
Players.PlayerRemoving:Connect(OnPlayerChange);

if InputService.TouchEnabled then
    local MobileGui = Instance.new("ScreenGui")
    MobileGui.Name = "LinoriaMobileUI"
    MobileGui.ZIndexBehavior = Enum.ZIndexBehavior.Global
    ProtectGui(MobileGui)
    MobileGui.Parent = CoreGui

    local BTN_W, BTN_H = 88, 30
    local BTN_GAP      = 40  

    local function CreateMobileButton(name, text, startPos)
        local Outer = Library:Create('Frame', {
            Name             = name .. "Outer",
            BackgroundColor3 = Library.OutlineColor,
            BorderSizePixel  = 0,
            Position         = startPos,
            Size             = UDim2.new(0, BTN_W, 0, BTN_H),
            ZIndex           = 300,
            Parent           = MobileGui,
            Active           = true,
        })
        Library:AddToRegistry(Outer, { BackgroundColor3 = 'OutlineColor' })

        local AccentFrame = Library:Create('Frame', {
            Name             = name .. "Accent",
            BackgroundColor3 = Library.AccentColor,
            BorderSizePixel  = 0,
            Position         = UDim2.new(0, 1, 0, 1),
            Size             = UDim2.new(1, -2, 1, -2),
            ZIndex           = 301,
            Parent           = Outer,
        })
        Library:AddToRegistry(AccentFrame, { BackgroundColor3 = 'AccentColor' })

        local Inner = Library:Create('Frame', {
            Name             = name .. "Inner",
            BackgroundColor3 = Color3.fromRGB(8, 8, 12),
            BorderSizePixel  = 0,
            Position         = UDim2.new(0, 1, 0, 1),
            Size             = UDim2.new(1, -2, 1, -2),
            ZIndex           = 302,
            Parent           = AccentFrame,
        })

        local GradientOverlay = Library:Create('Frame', {
            Name             = name .. "Gradient",
            BackgroundColor3 = Color3.new(1, 1, 1), 
            BorderSizePixel  = 0,
            Size             = UDim2.new(1, 0, 1, 0),
            ZIndex           = 303,
            Parent           = Inner,
        })
        Library:Create('UIGradient', {
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0.90), 
                NumberSequenceKeypoint.new(1, 1.0)   
            }),
            Rotation = 90,
            Parent = GradientOverlay,
        })

        local Btn = Library:Create('TextButton', {
            Name                = name .. "Btn",
            BackgroundTransparency = 1,
            Size                = UDim2.new(1, 0, 1, 0),
            Font                = Enum.Font.Code,
            Text                = text,
            TextColor3          = Color3.fromRGB(255, 255, 255),
            TextSize            = Library.FontSize - 1,
            ZIndex              = 304,
            Parent              = Inner,
            Active              = true,
        })

        return Outer, Btn
    end

    local ToggleOuter, ToggleBtn = CreateMobileButton("Toggle", "Toggle UI",  UDim2.new(0, 10, 0, 10))
    local LockOuter,   LockBtn  = CreateMobileButton("Lock",   "Unlock UI",  UDim2.new(0, 10, 0, 10 + BTN_H + (BTN_GAP - BTN_H)))

    local IsUnlocked = false

    local function BindMobileButtonAction(Btn, Outer, ClickAction)
        local dragging  = false
        local dragInput = nil
        local dragStart = nil
        local startPos  = nil
        local hasMoved  = false

        Btn.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
                dragging  = true
                hasMoved  = false
                dragStart = input.Position
                startPos  = Outer.Position
                dragInput = input

                local connection
                connection = input.Changed:Connect(function()
                    if input.UserInputState == Enum.UserInputState.End then
                        dragging = false
                        connection:Disconnect()
                        if not hasMoved then
                            ClickAction()
                        end
                    end
                end)
            end
        end)

        InputService.InputChanged:Connect(function(input)
            if input == dragInput and dragging then
                local delta = input.Position - dragStart
                if delta.Magnitude > 3 then
                    hasMoved = true
                end
                if IsUnlocked and hasMoved then
                    Outer.Position = UDim2.new(
                        startPos.X.Scale, startPos.X.Offset + delta.X,
                        startPos.Y.Scale, startPos.Y.Offset + delta.Y
                    )
                end
            end
        end)
    end

    BindMobileButtonAction(ToggleBtn, ToggleOuter, function()
        Library:Toggle()
    end)

    BindMobileButtonAction(LockBtn, LockOuter, function()
        IsUnlocked = not IsUnlocked
        LockBtn.Text = IsUnlocked and "Lock UI" or "Unlock UI"
        LockBtn.TextColor3 = IsUnlocked
            and Library.AccentColor
            or  Color3.fromRGB(255, 255, 255)
    end)

    local _origUpdate = Library.UpdateColorsUsingRegistry
    Library.UpdateColorsUsingRegistry = function(self)
        Library.AccentColorDark = Library:GetDarkerColor(Library.AccentColor)
        _origUpdate(self)
        if Library.MenuLogo then
            Library.MenuLogo.ImageColor3 = Library.AccentColor
        end
        if Library.WindowGlow then
            Library.WindowGlow.Color = Library.AccentColor
        end
        if Library.InnerGlow then
            Library.InnerGlow.Color = Library.AccentColor
        end
        if Library.GlowPad then
            Library.GlowPad.BackgroundColor3 = Library.AccentColor
        end
    end
end

getgenv().Library = Library
return Library
