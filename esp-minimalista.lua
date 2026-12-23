-- ESP minimalista v2 / Roblox Luau / cliente.
-- 3 opcoes originais + 30 adicionais. INSERT alterna o menu.
-- Config JSON permanece local nesta sessao; use exportar/importar para transportar.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local me = Players.LocalPlayer
assert(me, "Execute no cliente Roblox.")
local playerGui = me:WaitForChild("PlayerGui", 10)
assert(playerGui, "PlayerGui indisponivel.")
local old = playerGui:FindFirstChild("ESP_Minimalista")
if old then old:Destroy() end

local schema = {
    {key="box", label="Box", tab="ESP", default=false},
    {key="names", label="Nome", tab="ESP", default=false},
    {key="health", label="Barra de vida", tab="ESP", default=false},
    {key="enabled", label="Ativar ESP", tab="ESP", default=false},
    {key="tracers", label="Linhas", tab="ESP", default=false},
    {key="distance", label="Distancia", tab="ESP", default=false},
    {key="healthText", label="Vida numerica", tab="ESP", default=false},
    {key="maxHealth", label="Mostrar vida maxima", tab="ESP", default=false},
    {key="fill", label="Preencher box", tab="ESP", default=false},
    {key="head", label="Marcador de cabeca", tab="ESP", default=false},
    {key="ignoreTeam", label="Ocultar aliados", tab="ESP", default=false},
    {key="onlyTeam", label="Somente aliados", tab="ESP", default=false},
    {key="hideDead", label="Ocultar mortos", tab="ESP", default=true},
    {key="hideNeutral", label="Ocultar sem equipe", tab="ESP", default=false},
    {key="textOutline", label="Contorno do texto", tab="ESTILO", default=true},
    {key="textBackground", label="Fundo do texto", tab="ESTILO", default=false},
    {key="teamColors", label="Cores das equipes", tab="ESTILO", default=false},
    {key="displayName", label="Usar nome de exibicao", tab="ESTILO", default=true},
    {key="coloredHealth", label="Vida com gradiente", tab="ESTILO", default=true},
    {key="maxRange", label="Alcance (studs)", tab="CONFIG", default=4, values={250,500,1000,2000,5000}},
    {key="boxStyle", label="Estilo do box", tab="ESTILO", default=1, values={"Inteiro","Cantos"}},
    {key="boxThickness", label="Espessura do box", tab="ESTILO", default=1, values={1,2,3,4}},
    {key="fillAlpha", label="Opacidade do box", tab="ESTILO", default=1, values={0.15,0.3,0.5,0.7}},
    {key="textSize", label="Tamanho do texto", tab="ESTILO", default=2, values={10,12,14,16}},
    {key="font", label="Fonte", tab="ESTILO", default=2, values={"Normal","Negrito","Mono"}},
    {key="tracerOrigin", label="Origem das linhas", tab="ESTILO", default=1, values={"Base","Centro","Topo"}},
    {key="tracerThickness", label="Espessura das linhas", tab="ESTILO", default=1, values={1,2,3,4}},
    {key="headSize", label="Raio da cabeca (px)", tab="ESTILO", default=2, values={4,6,8,10}},
    {key="palette", label="Cor principal", tab="ESTILO", default=1, values={"Branco","Vermelho","Mint","Violeta","Azul"}},
    {key="updateRate", label="Atualizacoes por segundo", tab="CONFIG", default=2, values={15,25,30,60}},
    {key="menuScale", label="Escala do menu", tab="CONFIG", default=2, values={0.75,1,1.15}},
    {key="menuOpacity", label="Transparencia do menu", tab="CONFIG", default=1, values={0,0.1,0.25}},
    {key="distanceStep", label="Arredondar distancia", tab="CONFIG", default=1, values={1,10,50}}
}
local cfg, specs = {}, {}
for _, spec in ipairs(schema) do cfg[spec.key] = spec.default; specs[spec.key] = spec end
local function value(key)
    local spec = specs[key]
    return spec.values and spec.values[cfg[key]] or cfg[key]
end
local function defaults()
    for _, spec in ipairs(schema) do cfg[spec.key] = spec.default end
end
local function validate(input)
    if type(input) ~= "table" or input.version ~= 2 or type(input.settings) ~= "table" then
        return nil, "JSON precisa de version: 2 e settings."
    end
    local clean = {}
    for _, spec in ipairs(schema) do
        local v = input.settings[spec.key]
        if v == nil then v = spec.default end
        if spec.values then
            if type(v) ~= "number" or v ~= v or v % 1 ~= 0 or v < 1 or v > #spec.values then
                return nil, "Valor invalido: " .. spec.key
            end
        elseif type(v) ~= "boolean" then
            return nil, "Booleano invalido: " .. spec.key
        end
        clean[spec.key] = v
    end
    if clean.onlyTeam then clean.ignoreTeam = false end
    return clean
end
local dark = Color3.fromRGB(14,14,17)
local card = Color3.fromRGB(27,27,32)
local white = Color3.fromRGB(240,240,245)
local muted = Color3.fromRGB(130,130,145)
local palette = {white, Color3.fromRGB(255,80,85), Color3.fromRGB(130,240,180),
    Color3.fromRGB(190,155,255), Color3.fromRGB(120,190,255)}
local fonts = {Enum.Font.Gotham, Enum.Font.GothamBold, Enum.Font.Code}
local connections, markers, refreshers = {}, {}, {}
local stopped = false
local function mk(class, props, parent)
    local item = Instance.new(class)
    for k,v in pairs(props) do item[k] = v end
    item.Parent = parent
    return item
end
local function round(item, radius)
    mk("UICorner", {CornerRadius=UDim.new(0,radius)}, item)
    return item
end
local function on(signal, fn)
    connections[#connections+1] = signal:Connect(fn)
end
local gui = mk("ScreenGui", {
    Name="ESP_Minimalista", ResetOnSpawn=false, IgnoreGuiInset=true,
    DisplayOrder=1000, ZIndexBehavior=Enum.ZIndexBehavior.Global
}, playerGui)
local menu = round(mk("Frame", {
    Position=UDim2.fromOffset(24,60), Size=UDim2.fromOffset(340,460),
    BackgroundColor3=dark, BorderSizePixel=0, ZIndex=10
}, gui), 12)
mk("UIStroke", {Color=card, Thickness=1}, menu)
local scale = mk("UIScale", {Scale=1}, menu)
local header = mk("TextLabel", {
    Text="ESP  /  MINIMAL", Font=Enum.Font.GothamBold, TextSize=14,
    TextColor3=white, TextXAlignment=Enum.TextXAlignment.Left,
    Position=UDim2.fromOffset(14,0), Size=UDim2.fromOffset(238,46),
    BackgroundTransparency=1, Active=true, ZIndex=11
}, menu)
local function smallButton(label, x)
    return round(mk("TextButton", {
        Text=label, Font=Enum.Font.GothamBold, TextSize=16, TextColor3=white,
        Position=UDim2.fromOffset(x,10), Size=UDim2.fromOffset(28,28),
        BackgroundColor3=card, BorderSizePixel=0, ZIndex=12
    }, menu), 7)
end
local minimize, close = smallButton("−",266), smallButton("×",300)
local launcher = round(mk("TextButton", {
    Text="ESP", Font=Enum.Font.GothamBold, TextSize=12, TextColor3=white,
    Position=UDim2.fromOffset(24,60), Size=UDim2.fromOffset(48,48),
    BackgroundColor3=dark, BorderSizePixel=0, Visible=false, ZIndex=20
}, gui), 12)
mk("UIStroke", {Color=muted, Thickness=1}, launcher)
local status = mk("TextLabel", {
    Text="ESP desligado  /  INSERT: menu", Font=Enum.Font.Gotham, TextSize=10,
    TextColor3=muted, BackgroundTransparency=1, TextXAlignment=Enum.TextXAlignment.Left,
    Position=UDim2.fromOffset(14,428), Size=UDim2.fromOffset(310,24), ZIndex=11
}, menu)
local function message(text) status.Text = text end
local function fit(item)
    local size = gui.AbsoluteSize
    if size.X <= 0 or size.Y <= 0 then return end
    item.Position = UDim2.fromOffset(
        math.clamp(item.Position.X.Offset,0,math.max(0,size.X-item.AbsoluteSize.X)),
        math.clamp(item.Position.Y.Offset,0,math.max(0,size.Y-item.AbsoluteSize.Y)))
end
local function layout()
    local vp = gui.AbsoluteSize
    if vp.X > 0 and vp.Y > 0 then
        scale.Scale = math.max(0.1,math.min(value("menuScale"),(vp.X-16)/340,(vp.Y-16)/460))
    end
    menu.BackgroundTransparency = value("menuOpacity")
    fit(menu); fit(launcher)
end
local pages, navs = {}, {}
local selected = "ESP"
local function switchTab(name)
    selected = name
    for key,page in pairs(pages) do
        page.Visible = key == name
        navs[key].BackgroundColor3 = key == name and card or dark
        navs[key].TextColor3 = key == name and white or muted
    end
end
for i,name in ipairs({"ESP","ESTILO","CONFIG"}) do
    local nav = round(mk("TextButton", {
        Text=name, Font=Enum.Font.GothamBold, TextSize=11, TextColor3=muted,
        Position=UDim2.fromOffset(12+(i-1)*108,48), Size=UDim2.fromOffset(100,32),
        BackgroundColor3=dark, BorderSizePixel=0, ZIndex=11
    }, menu), 7)
    local page = mk("ScrollingFrame", {
        Position=UDim2.fromOffset(12,90), Size=UDim2.fromOffset(316,326),
        CanvasSize=UDim2.fromOffset(0,0), AutomaticCanvasSize=Enum.AutomaticSize.Y,
        ScrollBarThickness=3, ScrollingDirection=Enum.ScrollingDirection.Y,
        BackgroundTransparency=1, BorderSizePixel=0, Visible=false, ZIndex=11
    }, menu)
    mk("UIListLayout", {Padding=UDim.new(0,7), SortOrder=Enum.SortOrder.LayoutOrder}, page)
    mk("UIPadding", {PaddingBottom=UDim.new(0,5), PaddingRight=UDim.new(0,6)}, page)
    pages[name], navs[name] = page, nav
    local tabName = name
    on(nav.Activated, function() switchTab(tabName) end)
end
local function refresh()
    for _,fn in ipairs(refreshers) do fn() end
    layout()
end
for index,spec in ipairs(schema) do
    local setting = spec
    local row = round(mk("TextButton", {
        Name="Option_"..spec.key, Text="", Size=UDim2.new(1,0,0,38),
        BackgroundColor3=card, BorderSizePixel=0, LayoutOrder=(spec.key == "enabled" and 0 or index), ZIndex=12
    }, pages[spec.tab]), 8)
    mk("TextLabel", {
        Text=spec.label, Font=Enum.Font.Gotham, TextSize=11, TextColor3=white,
        TextXAlignment=Enum.TextXAlignment.Left, BackgroundTransparency=1,
        Position=UDim2.fromOffset(10,0), Size=UDim2.new(1,-114,1,0), ZIndex=13
    }, row)
    local state = mk("TextLabel", {
        Font=Enum.Font.GothamBold, TextSize=10, TextColor3=white,
        TextXAlignment=Enum.TextXAlignment.Right, BackgroundTransparency=1,
        Position=UDim2.new(1,-100,0,0), Size=UDim2.fromOffset(90,38), ZIndex=13
    }, row)
    refreshers[#refreshers+1] = function()
        local v = cfg[setting.key]
        state.Text = setting.values and tostring(value(setting.key)) or (v and "ON" or "OFF")
        state.TextColor3 = (setting.values or v) and white or muted
    end
    on(row.Activated, function()
        if setting.values then cfg[setting.key] = cfg[setting.key] % #setting.values + 1
        else cfg[setting.key] = not cfg[setting.key] end
        if setting.key == "onlyTeam" and cfg.onlyTeam then cfg.ignoreTeam = false end
        if setting.key == "ignoreTeam" and cfg.ignoreTeam then cfg.onlyTeam = false end
        refresh()
        message(cfg.enabled and "ESP ativo  /  INSERT: menu" or "ESP desligado  /  INSERT: menu")
    end)
end

local saved = playerGui:FindFirstChild("ESP_Minimalista_ConfigJSON")
if saved and not saved:IsA("StringValue") then saved = nil end
if not saved then saved = mk("StringValue", {Name="ESP_Minimalista_ConfigJSON", Value=""}, playerGui) end
local jsonBox = mk("TextBox", {
    Name="ConfigJSON", Text="", PlaceholderText="JSON: exporte ou cole aqui para importar",
    ClearTextOnFocus=false, MultiLine=true, TextWrapped=true, TextSize=10,
    Font=Enum.Font.Code, TextColor3=white, TextXAlignment=Enum.TextXAlignment.Left,
    TextYAlignment=Enum.TextYAlignment.Top, BackgroundColor3=card, BorderSizePixel=0,
    Size=UDim2.new(1,0,0,110), LayoutOrder=100, ZIndex=12
}, pages.CONFIG)
local function encode()
    return HttpService:JSONEncode({version=2,settings=cfg})
end
local function loadConfig(text)
    if #text > 20000 then message("JSON muito grande."); return end
    local ok, data = pcall(function() return HttpService:JSONDecode(text) end)
    if not ok then message("JSON invalido."); return end
    local clean, err = validate(data)
    if not clean then message(err); return end
    cfg = clean
    -- Restaurar configuracao nao ativa o ESP automaticamente.
    cfg.enabled = false
    refresh()
    message("Configuracao carregada; ative o ESP.")
end
local function action(label, order, fn)
    local b = round(mk("TextButton", {
        Name="Action_"..order, Text=label, Font=Enum.Font.GothamBold, TextSize=11,
        TextColor3=white, BackgroundColor3=card, BorderSizePixel=0,
        Size=UDim2.new(1,0,0,34), LayoutOrder=order, ZIndex=12
    }, pages.CONFIG), 7)
    on(b.Activated, fn)
end
action("Salvar nesta sessao",101,function()
    saved.Value = encode(); message("Salvo nesta sessao.")
end)
action("Carregar desta sessao",102,function()
    if saved.Value == "" then message("Nenhuma configuracao salva.") else loadConfig(saved.Value) end
end)
action("Exportar JSON para o campo",103,function()
    jsonBox.Text = encode(); message("Copie o JSON do campo para guardar.")
end)
action("Importar JSON do campo",104,function() loadConfig(jsonBox.Text) end)
action("Restaurar padroes",105,function()
    defaults(); refresh(); message("Padroes restaurados; ESP desligado.")
end)

local function compact(state)
    menu.Visible = not state; launcher.Visible = state
    fit(state and launcher or menu)
end
local function draggable(handle, item, tap)
    local active, origin, initial, mouse, moved
    on(handle.InputBegan,function(input)
        if active then return end
        mouse = input.UserInputType == Enum.UserInputType.MouseButton1
        if not mouse and input.UserInputType ~= Enum.UserInputType.Touch then return end
        active,origin,initial,moved = input,input.Position,item.Position,false
    end)
    on(UIS.InputChanged,function(input)
        if not active then return end
        if input ~= active and not (mouse and input.UserInputType == Enum.UserInputType.MouseMovement) then return end
        local delta = input.Position-origin
        if delta.Magnitude > 6 then moved = true end
        if moved then
            item.Position = UDim2.fromOffset(initial.X.Offset+delta.X,initial.Y.Offset+delta.Y)
            fit(item)
        end
    end)
    on(UIS.InputEnded,function(input)
        if input ~= active then return end
        local clicked = not moved and (input.Position-origin).Magnitude <= 6
        active = nil
        if clicked and tap then tap() end
    end)
end
draggable(header,menu)
draggable(launcher,launcher,function() compact(false) end)
on(minimize.Activated,function() compact(true) end)
on(UIS.InputBegan,function(input,processed)
    if not processed and input.KeyCode == Enum.KeyCode.Insert then compact(menu.Visible) end
end)
on(gui:GetPropertyChangedSignal("AbsoluteSize"),layout)
on(menu:GetPropertyChangedSignal("AbsoluteSize"),function() fit(menu) end)

local function remove(player)
    local marker = markers[player]
    if marker then marker.layer:Destroy(); markers[player] = nil end
end
local function stop(destroyed)
    if stopped then return end
    stopped = true
    for _,connection in ipairs(connections) do connection:Disconnect() end
    for player in pairs(markers) do remove(player) end
    if not destroyed then gui:Destroy() end
end
on(gui.Destroying,function() stop(true) end)
on(close.Activated,function() stop(false) end)
on(Players.PlayerRemoving,remove)
local function markerFor(player)
    if markers[player] then return markers[player] end
    local layer = mk("Frame", {
        Name="ESP_"..player.UserId, BackgroundTransparency=1,
        Size=UDim2.fromScale(1,1), Visible=false, ZIndex=1
    },gui)
    local area = mk("Frame",{BackgroundColor3=white,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=1},layer)
    local stroke = mk("UIStroke",{Color=white,Thickness=1},area)
    local corners = {}
    for i=1,8 do corners[i] = mk("Frame",{BorderSizePixel=0,BackgroundColor3=white,ZIndex=2},layer) end
    local function label()
        return mk("TextLabel",{
            BackgroundColor3=dark, BackgroundTransparency=1,
            Size=UDim2.fromOffset(260,22), TextColor3=white,
            TextSize=12, Font=Enum.Font.GothamBold, TextStrokeTransparency=0.25,
            ZIndex=3
        },layer)
    end
    local name, hpText = label(), label()
    name.AnchorPoint = Vector2.new(0.5,1)
    hpText.AnchorPoint = Vector2.new(0.5,0)
    local health = mk("Frame",{BackgroundColor3=dark,BorderSizePixel=0,ZIndex=2},layer)
    local hp = mk("Frame",{
        AnchorPoint=Vector2.new(0,1),Position=UDim2.fromScale(0,1),BorderSizePixel=0,ZIndex=3
    },health)
    local tracer = mk("Frame",{AnchorPoint=Vector2.new(0.5,0.5),BorderSizePixel=0,ZIndex=1},layer)
    local head = round(mk("Frame",{BackgroundTransparency=1,AnchorPoint=Vector2.new(0.5,0.5),ZIndex=2},layer),100)
    local headStroke = mk("UIStroke",{Color=white,Thickness=1},head)
    local m = {layer=layer,area=area,stroke=stroke,corners=corners,name=name,hpText=hpText,
        health=health,hp=hp,tracer=tracer,head=head,headStroke=headStroke}
    markers[player] = m
    return m
end
local function hideAll()
    for _,m in pairs(markers) do m.layer.Visible = false end
end
local function sameTeam(player)
    return me.Team ~= nil and not me.Neutral and not player.Neutral and player.Team == me.Team
end
local function allowed(player,humanoid)
    if cfg.hideDead and humanoid.Health <= 0 then return false end
    if cfg.hideNeutral and (player.Neutral or player.Team == nil) then return false end
    local ally = sameTeam(player)
    return not (cfg.ignoreTeam and ally) and not (cfg.onlyTeam and not ally)
end
local function place(frame,x,y,w,h)
    frame.Position = UDim2.fromOffset(x,y)
    frame.Size = UDim2.fromOffset(w,h)
end
local function styleLabel(label,color)
    label.TextColor3 = color
    label.Font = fonts[cfg.font]
    label.TextSize = value("textSize")
    label.TextStrokeTransparency = cfg.textOutline and 0.25 or 1
    label.BackgroundTransparency = cfg.textBackground and 0.3 or 1
    label.Size = UDim2.fromOffset(260,value("textSize")*2+8)
end
local function render(m,player,humanoid,head,top,bottom,headScreen,dist,vp)
    local h = bottom.Y-top.Y
    local center = (top.X+bottom.X)/2
    local w, x, y = h*0.55, center-h*0.275, top.Y
    local color = palette[cfg.palette]
    if cfg.teamColors and player.Team and not player.Neutral then color = player.TeamColor.Color end
    m.layer.Visible = true
    place(m.area,x,y,w,h)
    m.area.Visible = cfg.box or cfg.fill
    m.area.BackgroundColor3 = color
    m.area.BackgroundTransparency = cfg.fill and 1-value("fillAlpha") or 1
    m.stroke.Enabled = cfg.box and cfg.boxStyle == 1
    m.stroke.Thickness = value("boxThickness")
    m.stroke.Color = color
    local t = value("boxThickness")
    local length = math.max(t,math.min(w,h)*0.25)
    local rectangles = {
        {x,y,length,t},{x,y,t,length},{x+w-length,y,length,t},{x+w-t,y,t,length},
        {x,y+h-t,length,t},{x,y+h-length,t,length},
        {x+w-length,y+h-t,length,t},{x+w-t,y+h-length,t,length}
    }
    for i,segment in ipairs(m.corners) do
        segment.Visible = cfg.box and cfg.boxStyle == 2
        segment.BackgroundColor3 = color
        local rect = rectangles[i]
        place(segment,rect[1],rect[2],rect[3],rect[4])
    end
    local lines = {}
    if cfg.names then lines[#lines+1] = cfg.displayName and player.DisplayName or player.Name end
    if cfg.distance then
        local step = value("distanceStep")
        lines[#lines+1] = tostring(math.floor(dist/step+0.5)*step).." studs"
    end
    m.name.Visible = #lines > 0
    m.name.Text = table.concat(lines,"\n")
    m.name.Position = UDim2.fromOffset(center,y-3)
    styleLabel(m.name,color)
    local ratio = math.clamp(humanoid.Health/math.max(humanoid.MaxHealth,1),0,1)
    local hpColor = cfg.coloredHealth and Color3.fromRGB(255*(1-ratio),255*ratio,60) or color
    m.health.Visible = cfg.health
    place(m.health,x-7,y,3,h)
    m.hp.Size = UDim2.fromScale(1,ratio)
    m.hp.BackgroundColor3 = hpColor
    m.hpText.Visible = cfg.healthText or cfg.maxHealth
    local current = tostring(math.floor(math.max(0,humanoid.Health)+0.5))
    local maximum = tostring(math.floor(math.max(0,humanoid.MaxHealth)+0.5))
    if cfg.healthText then
        m.hpText.Text = cfg.maxHealth and current.." / "..maximum.." HP" or current.." HP"
    else m.hpText.Text = "MAX "..maximum.." HP" end
    m.hpText.Position = UDim2.fromOffset(center,bottom.Y+3)
    styleLabel(m.hpText,hpColor)
    m.tracer.Visible = cfg.tracers
    if cfg.tracers then
        local fx,fy = vp.X/2, vp.Y
        if cfg.tracerOrigin == 2 then fy = vp.Y/2 elseif cfg.tracerOrigin == 3 then fy = 0 end
        local dx,dy = center-fx,bottom.Y-fy
        m.tracer.Position = UDim2.fromOffset(fx+dx/2,fy+dy/2)
        m.tracer.Size = UDim2.fromOffset(math.sqrt(dx*dx+dy*dy),value("tracerThickness"))
        m.tracer.Rotation = math.deg(math.atan2(dy,dx))
        m.tracer.BackgroundColor3 = color
    end
    m.head.Visible = cfg.head
    m.head.Position = UDim2.fromOffset(headScreen.X,headScreen.Y)
    m.head.Size = UDim2.fromOffset(value("headSize")*2,value("headSize")*2)
    m.headStroke.Color = color
end
local elapsed = 0
on(RunService.RenderStepped,function(dt)
    if stopped then return end
    elapsed = elapsed+dt
    local interval = 1/value("updateRate")
    if elapsed < interval then return end
    elapsed = elapsed % interval
    local camera = workspace.CurrentCamera
    local anyVisual = cfg.box or cfg.names or cfg.health or cfg.tracers or cfg.distance
        or cfg.healthText or cfg.maxHealth or cfg.fill or cfg.head
    if not cfg.enabled or not camera or not anyVisual then hideAll(); return end
    for _,player in ipairs(Players:GetPlayers()) do
        if player ~= me then
            local m = markers[player]
            if m then m.layer.Visible = false end
            local character = player.Character
            local humanoid = character and character:FindFirstChildOfClass("Humanoid")
            local head = character and character:FindFirstChild("Head")
            local root = character and character:FindFirstChild("HumanoidRootPart")
            if humanoid and head and head:IsA("BasePart") and root and root:IsA("BasePart")
                and allowed(player,humanoid) then
                local dist = (camera.CFrame.Position-root.Position).Magnitude
                if dist <= value("maxRange") then
                    local top,a = camera:WorldToViewportPoint(head.Position+Vector3.new(0,head.Size.Y/2+0.35,0))
                    local bottom,b = camera:WorldToViewportPoint(root.Position-Vector3.new(0,humanoid.HipHeight+root.Size.Y/2+1.5,0))
                    local hs = camera:WorldToViewportPoint(head.Position)
                    local height = bottom.Y-top.Y
                    if a and b and top.Z > 0 and bottom.Z > 0 and height >= 5 and height < camera.ViewportSize.Y*2 then
                        m = m or markerFor(player)
                        render(m,player,humanoid,head,top,bottom,hs,dist,camera.ViewportSize)
                    end
                end
            end
        end
    end
end)
switchTab(selected)
refresh()
