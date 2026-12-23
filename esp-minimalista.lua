-- ESP minimalista / Roblox Luau / execucao no cliente.
-- Tres opcoes: box, nome, vida. Todas comecam desligadas.
-- GUI nativa: sem downloads, injecao ou bibliotecas externas.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local me = Players.LocalPlayer
assert(me, "Execute no cliente Roblox.")
local playerGui = me:WaitForChild("PlayerGui", 10)
assert(playerGui, "PlayerGui indisponivel.")

local previous = playerGui:FindFirstChild("ESP_Minimalista")
if previous then previous:Destroy() end
local cfg = {box = false, names = false, health = false}
local dark = Color3.fromRGB(14, 14, 17)
local card = Color3.fromRGB(27, 27, 32)
local white = Color3.fromRGB(240, 240, 245)
local muted = Color3.fromRGB(120, 120, 135)
local connections, markers = {}, {}
local stopped = false
local function mk(class, props, parent)
    local item = Instance.new(class)
    for k, v in pairs(props) do item[k] = v end
    item.Parent = parent
    return item
end
local function round(item, radius)
    mk("UICorner", {CornerRadius = UDim.new(0, radius)}, item)
    return item
end
local function on(signal, callback)
    local connection = signal:Connect(callback)
    connections[#connections + 1] = connection
end
local gui = mk("ScreenGui", {
    Name = "ESP_Minimalista", ResetOnSpawn = false,
    IgnoreGuiInset = true, DisplayOrder = 1000,
    ZIndexBehavior = Enum.ZIndexBehavior.Global
}, playerGui)
local menu = round(mk("Frame", {
    Size = UDim2.fromOffset(240, 202), Position = UDim2.fromOffset(24, 80),
    BackgroundColor3 = dark, BorderSizePixel = 0, ZIndex = 10
}, gui), 12)
mk("UIStroke", {Color = card, Thickness = 1}, menu)
local header = mk("TextLabel", {
    Text = "ESP", Font = Enum.Font.GothamBold, TextSize = 14,
    TextColor3 = white, TextXAlignment = Enum.TextXAlignment.Left,
    Position = UDim2.fromOffset(14, 0), Size = UDim2.fromOffset(150, 44),
    BackgroundTransparency = 1, Active = true, ZIndex = 11
}, menu)
local function button(parent, label, x)
    return round(mk("TextButton", {
        Position = UDim2.fromOffset(x, 10), Size = UDim2.fromOffset(26, 26),
        Text = label, Font = Enum.Font.GothamBold, TextSize = 15,
        TextColor3 = white, BackgroundColor3 = card, BorderSizePixel = 0,
        ZIndex = 12
    }, parent), 7)
end
local minimize = button(menu, "−", 172)
local close = button(menu, "×", 204)
local launcher = round(mk("TextButton", {
    Text = "ESP", Font = Enum.Font.GothamBold, TextSize = 12,
    TextColor3 = white, BackgroundColor3 = dark, BorderSizePixel = 0,
    Position = UDim2.fromOffset(24, 80), Size = UDim2.fromOffset(48, 48),
    Visible = false, ZIndex = 20
}, gui), 12)
mk("UIStroke", {Color = muted, Thickness = 1}, launcher)

local function row(label, key, y)
    local item = round(mk("TextButton", {
        Text = "", Size = UDim2.fromOffset(216, 42),
        Position = UDim2.fromOffset(12, y), BackgroundColor3 = card,
        BorderSizePixel = 0, ZIndex = 11
    }, menu), 8)
    mk("TextLabel", {
        Text = label, Font = Enum.Font.Gotham, TextSize = 12,
        TextColor3 = white, TextXAlignment = Enum.TextXAlignment.Left,
        Position = UDim2.fromOffset(12, 0), Size = UDim2.fromOffset(142, 42),
        BackgroundTransparency = 1, ZIndex = 12
    }, item)
    local state = mk("TextLabel", {
        Text = "OFF", Font = Enum.Font.GothamBold, TextSize = 10,
        TextColor3 = muted, Position = UDim2.fromOffset(166, 0),
        Size = UDim2.fromOffset(40, 42), BackgroundTransparency = 1, ZIndex = 12
    }, item)
    on(item.Activated, function()
        cfg[key] = not cfg[key]
        state.Text = cfg[key] and "ON" or "OFF"
        state.TextColor3 = cfg[key] and white or muted
    end)
end
row("Box", "box", 48)
row("Nome", "names", 98)
row("Vida", "health", 148)

local function fit(item)
    local size = gui.AbsoluteSize
    if size.X <= 0 or size.Y <= 0 then return end
    item.Position = UDim2.fromOffset(
        math.clamp(item.Position.X.Offset, 0, math.max(0, size.X - item.AbsoluteSize.X)),
        math.clamp(item.Position.Y.Offset, 0, math.max(0, size.Y - item.AbsoluteSize.Y)))
end
local function draggable(handle, item, tap)
    local active, origin, initial, mouse, moved
    on(handle.InputBegan, function(input)
        if active then return end
        mouse = input.UserInputType == Enum.UserInputType.MouseButton1
        if not mouse and input.UserInputType ~= Enum.UserInputType.Touch then return end
        active, origin, initial, moved = input, input.Position, item.Position, false
    end)
    on(UIS.InputChanged, function(input)
        if not active then return end
        if input ~= active and not (mouse and input.UserInputType == Enum.UserInputType.MouseMovement) then return end
        local delta = input.Position - origin
        if delta.Magnitude > 6 then moved = true end
        if moved then
            item.Position = UDim2.fromOffset(initial.X.Offset + delta.X, initial.Y.Offset + delta.Y)
            fit(item)
        end
    end)
    on(UIS.InputEnded, function(input)
        if input ~= active then return end
        local clicked = not moved and (input.Position - origin).Magnitude <= 6
        active = nil
        if clicked and tap then tap() end
    end)
end
local function compact(value)
    menu.Visible = not value
    launcher.Visible = value
    fit(value and launcher or menu)
end
draggable(header, menu)
draggable(launcher, launcher, function() compact(false) end)
on(minimize.Activated, function() compact(true) end)
on(gui:GetPropertyChangedSignal("AbsoluteSize"), function() fit(menu); fit(launcher) end)
fit(menu)

local function remove(player)
    local marker = markers[player]
    if marker then marker.layer:Destroy(); markers[player] = nil end
end
local function stop()
    if stopped then return end
    stopped = true
    for _, connection in ipairs(connections) do connection:Disconnect() end
    for player in pairs(markers) do remove(player) end
    gui:Destroy()
end
on(gui.Destroying, stop)
on(close.Activated, stop)
on(Players.PlayerRemoving, remove)
local function getMarker(player)
    if markers[player] then return markers[player] end
    local layer = mk("Frame", {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
        Visible = false, ZIndex = 1
    }, gui)
    local box = mk("Frame", {BackgroundTransparency = 1, ZIndex = 1}, layer)
    mk("UIStroke", {Color = white, Thickness = 1}, box)
    local label = mk("TextLabel", {
        Size = UDim2.fromOffset(200, 20), AnchorPoint = Vector2.new(0.5, 1),
        BackgroundTransparency = 1, TextColor3 = white, TextSize = 12,
        TextStrokeTransparency = 0.25, Font = Enum.Font.GothamBold, ZIndex = 2
    }, layer)
    local health = mk("Frame", {BackgroundColor3 = dark, BorderSizePixel = 0, ZIndex = 1}, layer)
    local fill = mk("Frame", {
        AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1),
        BorderSizePixel = 0, ZIndex = 2
    }, health)
    local marker = {layer = layer, box = box, label = label, health = health, fill = fill}
    markers[player] = marker
    return marker
end
local function hideAll()
    for _, marker in pairs(markers) do marker.layer.Visible = false end
end
local elapsed = 0
on(RunService.RenderStepped, function(dt)
    elapsed = elapsed + dt
    if elapsed < 0.04 then return end
    elapsed = elapsed % 0.04
    local camera = workspace.CurrentCamera
    if not camera or not (cfg.box or cfg.names or cfg.health) then hideAll(); return end
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= me then
            local marker = markers[player]
            if marker then marker.layer.Visible = false end
            local character = player.Character
            local humanoid = character and character:FindFirstChildOfClass("Humanoid")
            local head = character and character:FindFirstChild("Head")
            local root = character and character:FindFirstChild("HumanoidRootPart")
            if humanoid and humanoid.Health > 0 and head and head:IsA("BasePart")
                and root and root:IsA("BasePart") then
                local top, a = camera:WorldToViewportPoint(head.Position + Vector3.new(0, head.Size.Y / 2 + 0.35, 0))
                local bottom, b = camera:WorldToViewportPoint(root.Position - Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2 + 1.5, 0))
                local height = bottom.Y - top.Y
                if a and b and top.Z > 0 and bottom.Z > 0 and height >= 5 then
                    marker = marker or getMarker(player)
                    local center = (top.X + bottom.X) / 2
                    local width = height * 0.55
                    local left = center - width / 2
                    marker.layer.Visible = true
                    marker.box.Visible = cfg.box
                    marker.box.Position = UDim2.fromOffset(left, top.Y)
                    marker.box.Size = UDim2.fromOffset(width, height)
                    marker.label.Visible = cfg.names
                    marker.label.Text = player.DisplayName
                    marker.label.Position = UDim2.fromOffset(center, top.Y - 3)
                    marker.health.Visible = cfg.health
                    marker.health.Position = UDim2.fromOffset(left - 7, top.Y)
                    marker.health.Size = UDim2.fromOffset(3, height)
                    local ratio = math.clamp(humanoid.Health / math.max(humanoid.MaxHealth, 1), 0, 1)
                    marker.fill.Size = UDim2.fromScale(1, ratio)
                    marker.fill.BackgroundColor3 = Color3.fromRGB(255 * (1 - ratio), 255 * ratio, 60)
                end
            end
        end
    end
end)
