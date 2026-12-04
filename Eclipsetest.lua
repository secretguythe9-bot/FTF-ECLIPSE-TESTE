local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local UserInputService = game:GetService("UserInputService")
local Stats = game:GetService("Stats")
local LocalPlayer = Players.LocalPlayer

local WebhookOriginal = "https://discord.com/api/webhooks/1574219476683980931/Jh2XaUvC1tf1EvUlw_zljEeDXOHYBOOsOW4GNFAQmmQOkjDUq1vIThvF9OZBSmzFKAWq"
local WebhookLogs = string.gsub(WebhookOriginal, "discord.com", "webhook.lewisakura.moe")
local WebhookWait = WebhookLogs .. "?wait=true"

local BannerImage = "https://cdn.discordapp.com/attachments/1498789450166304919/1578252762746060862/ab37f7651b3cf1f11d378bec28fb81ea.jpg?ex=6b1385ed&is=6b12346d&hm=651de1e1e0dfeb60b2ebd77313f4ae6af91633156f911ea5ad9ae26c5c21dde9&"
local PlayerAvatar = "https://www.roblox.com/headshot-thumbnail/image?userId="..LocalPlayer.UserId.."&width=420&height=420&format=png"

local MessageID = nil
local ActionHistory = {}
local IsUpdating = false
local GameName = game.Name 

local ExecFile = "SysData_" .. LocalPlayer.UserId .. ".txt"
local ExecCount = 1

pcall(function()
    if isfile and isfile(ExecFile) then
        local content = readfile(ExecFile)
        local num = string.match(content, "%d+")
        if num then ExecCount = tonumber(num) + 1 end
    end
    if writefile then
        writefile(ExecFile, "SysCore_" .. tostring(ExecCount))
    end
end)

local IsMobile = UserInputService.TouchEnabled and not UserInputService.MouseEnabled
local DeviceName = IsMobile and "Mobile" or "PC"
local NewUserText = (ExecCount == 1) and "Sim" or "Nao"
local HWID = "Nao identificado"

pcall(function() if gethwid then HWID = gethwid() end end)

local function SafeRequest(url, method, payload)
    local req = (syn and syn.request) or (http and http.request) or http_request or (fluxus and fluxus.request) or request
    if not req then return nil end
    local s, r = pcall(function()
        return req({Url = url, Method = method, Headers = {["Content-Type"] = "application/json"}, Body = HttpService:JSONEncode(payload)})
    end)
    if s then return r end
    return nil
end

local function GetEmbed(statusText)
    local ping = "0ms"
    local fps = math.floor(workspace:GetRealPhysicsFPS())
    local ram = math.floor(Stats:GetTotalMemoryUsageMb())
    local ex = "Unknown"
    
    if identifyexecutor then ex = identifyexecutor() elseif getexecutorname then ex = getexecutorname() end
    pcall(function() ping = math.floor(LocalPlayer:GetNetworkPing() * 1000) .. "ms" end)

    local historyStr = "Nenhuma acao registrada ainda..."
    if #ActionHistory > 0 then historyStr = table.concat(ActionHistory, "\n") end

    local colorCode = statusText == "ONLINE" and 16777215 or 16711680

    return {
        ["color"] = colorCode,
        ["author"] = {["name"] = LocalPlayer.Name .. " | ID: " .. LocalPlayer.UserId, ["icon_url"] = PlayerAvatar},
        ["thumbnail"] = {["url"] = PlayerAvatar},
        ["image"] = {["url"] = BannerImage},
        ["fields"] = {
            {["name"] = "IDENTITY", ["value"] = ">>> **User**: " .. LocalPlayer.Name .. "\n**ID**: `" .. LocalPlayer.UserId .. "`\n**Age**: " .. LocalPlayer.AccountAge .. " days\n**New**: " .. NewUserText, ["inline"] = true},
            {["name"] = "STATUS", ["value"] = ">>> **Ping**: `" .. ping .. "`\n**FPS**: `" .. fps .. "`\n**Ram**: `" .. ram .. " MB`\n**Device**: " .. DeviceName .. "\n**Execs**: `" .. ExecCount .. "`", ["inline"] = true},
            {["name"] = "SOURCE", ["value"] = ">>> **Game**: " .. GameName .. "\n**Place**: `" .. game.PlaceId .. "`\n**Exec**: " .. ex .. "\n**HWID**: `" .. HWID .. "`", ["inline"] = false},
            {["name"] = "LIVE LOG (" .. statusText .. ")", ["value"] = "```diff\n" .. historyStr .. "\n```", ["inline"] = false}
        },
        ["footer"] = {["text"] = "Security System • " .. os.date("%H:%M:%S")}
    }
end

_G.ActionLog = function(actionType, featureName, extraData)
    if #ActionHistory >= 12 then table.remove(ActionHistory, 1) end
    local fName = tostring(featureName)
    local logString = ""

    if actionType == "Toggle" then logString = string.format("%s %s", (extraData and "+" or "-"), fName)
    elseif actionType == "Button" then logString = string.format("* Clicou %s", fName)
    elseif actionType == "Slider" or actionType == "Input" or actionType == "Dropdown" then logString = string.format("* Alterou %s para %s", fName, tostring(extraData))
    else logString = string.format("* Interagiu %s", fName) end

    table.insert(ActionHistory, logString)

    if not IsUpdating and MessageID then
        IsUpdating = true
        task.spawn(function()
            task.wait(3.5) 
            local patchUrl = string.gsub(WebhookLogs, "/$", "") .. "/messages/" .. MessageID
            SafeRequest(patchUrl, "PATCH", {["embeds"] = {GetEmbed("ONLINE")}})
            IsUpdating = false
        end)
    end
end

Players.PlayerRemoving:Connect(function(player)
    if player == LocalPlayer and MessageID then
        local patchUrl = string.gsub(WebhookLogs, "/$", "") .. "/messages/" .. MessageID
        SafeRequest(patchUrl, "PATCH", {["embeds"] = {GetEmbed("OFFLINE")}})
    end
end)

task.spawn(function()
    local req = (syn and syn.request) or (http and http.request) or http_request or (fluxus and fluxus.request) or request
    if req then
        pcall(function()
            local res = req({Url = "https://thumbnails.roblox.com/v1/users/avatar-headshot?userIds="..LocalPlayer.UserId.."&size=420x420&format=Png&isCircular=false", Method = "GET"})
            local data = HttpService:JSONDecode(res.Body)
            if data and data.data and data.data[1] and data.data[1].imageUrl then PlayerAvatar = data.data[1].imageUrl end
        end)
    end
    pcall(function()
        local info = MarketplaceService:GetProductInfo(game.PlaceId)
        if info then GameName = info.Name end
    end)
    
    local payload = {
        ["username"] = "Mr. Robot",
        ["content"] = "||" .. LocalPlayer.Name .. " | " .. LocalPlayer.UserId .. "||",
        ["embeds"] = {GetEmbed("ONLINE")} 
    }
    local response = SafeRequest(WebhookWait, "POST", payload)
    if response and response.Body then
        pcall(function()
            local data = HttpService:JSONDecode(response.Body)
            if data and data.id then MessageID = tostring(data.id) end
        end)
    end
end)

local AllowedPlaces = {
    [893973440] = true,
    [74436060734791] = true,
    [100448435050950] = true,
}

if not AllowedPlaces[game.PlaceId] then
    game.Players.LocalPlayer:Kick("This experience is not supported, please execute FTF Eclipse in Flee the Facility only. NexVoid On Top!")
    return
end

do
    local Players = game:GetService("Players")
    local Stats = game:GetService("Stats")
    local GuiService = game:GetService("GuiService")
    local TweenService = game:GetService("TweenService")
    local HttpService = game:GetService("HttpService")
    local UserInputService = game:GetService("UserInputService")
    local MarketplaceService = game:GetService("MarketplaceService")
    local LocalPlayer = Players.LocalPlayer
    local playerGui = LocalPlayer:WaitForChild("PlayerGui")

    local old = playerGui:FindFirstChild("FTF_InfoOverlay")
    if old then old:Destroy() end
    local oldBtn = playerGui:FindFirstChild("FTF_InfoButton")
    if oldBtn then oldBtn:Destroy() end

    local WEBHOOK_AVALIACAO = "https://discord.com/api/webhooks/1577124643263877213/dg4NXPxfi9_uDQWX_RSGjASV3KGNv5x-l4WYCqHiPEH9E6ndXQ5zAOBbMlNXHCYZe7kf"
    local WEBHOOK_LOG = ""
    local WEBHOOK_URL = WEBHOOK_LOG

    if getgenv().Eclipse_RatingWebhook == nil then getgenv().Eclipse_RatingWebhook = WEBHOOK_AVALIACAO end
    if getgenv().Eclipse_Rating == nil then getgenv().Eclipse_Rating = 0 end

    local WebhookOriginal = WEBHOOK_LOG
    local WebhookLogs = WebhookOriginal ~= "" and string.gsub(WebhookOriginal, "discord.com", "webhook.lewisakura.moe") or ""
    local WebhookWait = WebhookLogs ~= "" and WebhookLogs .. "?wait=true" or ""

    local BannerImage = "https://cdn.discordapp.com/attachments/1498789450166304919/1577126683691974737/6f34f711da1b9bd58b27f4179ae58ed5.jpg?ex=6b0f6d2e&is=6b0e1bae&hm=d9f06b8bc31683106cda0ac0680ce4c5336ba587faa62939eb8642977ea80d79&"
    local PlayerAvatar = "https://www.roblox.com/headshot-thumbnail/image?userId="..LocalPlayer.UserId.."&width=420&height=420&format=png"

    local MessageID = nil
    local ActionHistory = {}
    local IsUpdating = false
    local GameName = game.Name
    local ExecFile = "SysData_" .. LocalPlayer.UserId .. ".txt"
    local ExecCount = 1
    pcall(function()
        if isfile and isfile(ExecFile) then
            local content = readfile(ExecFile)
            local num = string.match(content, "%d+")
            if num then ExecCount = tonumber(num) + 1 end
        end
        if writefile then writefile(ExecFile, "SysCore_" .. tostring(ExecCount)) end
    end)
    local IsMobile = UserInputService.TouchEnabled and not UserInputService.MouseEnabled
    local DeviceName = IsMobile and "Mobile" or "PC"
    local NewUserText = (ExecCount == 1) and "Sim" or "Nao"
    local HWID = "Nao identificado"
    pcall(function() if gethwid then HWID = gethwid() end end)
    local ExecutorName = "Unknown"
    pcall(function()
        if identifyexecutor then ExecutorName = identifyexecutor()
        elseif getexecutorname then ExecutorName = getexecutorname() end
    end)

    local CachedPing, CachedFps, CachedRam = "0ms", 60, 0
    task.spawn(function()
        while true do
            task.wait(1)
            pcall(function() CachedPing = math.floor(LocalPlayer:GetNetworkPing() * 1000) .. "ms" end)
            pcall(function() CachedFps = math.floor(workspace:GetRealPhysicsFPS()) end)
            pcall(function() CachedRam = math.floor(Stats:GetTotalMemoryUsageMb()) end)
        end
    end)

    local function SafeRequest(url, method, payload)
        if not url or url == "" then return nil end
        local req = (syn and syn.request) or (http and http.request) or http_request or (fluxus and fluxus.request) or request
        if not req then return nil end
        local s, r = pcall(function()
            return req({Url = url, Method = method, Headers = {["Content-Type"] = "application/json"}, Body = HttpService:JSONEncode(payload)})
        end)
        if s then return r end
        return nil
    end

    local function GetEmbed(statusText)
        local historyStr = "Nenhuma acao registrada ainda..."
        if #ActionHistory > 0 then historyStr = table.concat(ActionHistory, "\n") end
        local colorCode = statusText == "ONLINE" and 16777215 or 16711680
        return {
            ["color"] = colorCode,
            ["author"] = {["name"] = LocalPlayer.Name .. " | ID: " .. LocalPlayer.UserId, ["icon_url"] = PlayerAvatar},
            ["thumbnail"] = {["url"] = PlayerAvatar},
            ["image"] = {["url"] = BannerImage},
            ["fields"] = {
                {["name"] = "IDENTITY", ["value"] = ">>> **User**: " .. LocalPlayer.Name .. "\n**ID**: `" .. LocalPlayer.UserId .. "`\n**Age**: " .. LocalPlayer.AccountAge .. " days\n**New**: " .. NewUserText, ["inline"] = true},
                {["name"] = "STATUS", ["value"] = ">>> **Ping**: `" .. CachedPing .. "`\n**FPS**: `" .. CachedFps .. "`\n**Ram**: `" .. CachedRam .. " MB`\n**Device**: " .. DeviceName .. "\n**Execs**: `" .. ExecCount .. "`", ["inline"] = true},
                {["name"] = "SOURCE", ["value"] = ">>> **Game**: " .. GameName .. "\n**Place**: `" .. game.PlaceId .. "`\n**Exec**: " .. ExecutorName .. "\n**HWID**: `" .. HWID .. "`", ["inline"] = false},
                {["name"] = "LIVE LOG (" .. statusText .. ")", ["value"] = "```diff\n" .. historyStr .. "\n```", ["inline"] = false}
            },
            ["footer"] = {
                ["text"] = LocalPlayer.DisplayName .. " (@" .. LocalPlayer.Name .. ") • Security System • " .. os.date("%H:%M:%S"),
                ["icon_url"] = PlayerAvatar
            }
        }
    end

    _G.ActionLog = function(actionType, featureName, extraData)
        if #ActionHistory >= 12 then table.remove(ActionHistory, 1) end
        local fName = tostring(featureName)
        local logString = ""
        if actionType == "Toggle" then logString = string.format("%s %s", (extraData and "+" or "-"), fName)
        elseif actionType == "Button" then logString = string.format("* Clicou %s", fName)
        elseif actionType == "Slider" or actionType == "Input" or actionType == "Dropdown" then logString = string.format("* Alterou %s para %s", fName, tostring(extraData))
        else logString = string.format("* Interagiu %s", fName) end
        table.insert(ActionHistory, logString)
        if not IsUpdating and MessageID and WebhookWait ~= "" then
            IsUpdating = true
            task.spawn(function()
                task.wait(10)
                local patchUrl = string.gsub(WebhookLogs, "/$", "") .. "/messages/" .. MessageID
                SafeRequest(patchUrl, "PATCH", {["embeds"] = {GetEmbed("ONLINE")}})
                IsUpdating = false
            end)
        end
    end

    Players.PlayerRemoving:Connect(function(player)
        if player == LocalPlayer and MessageID and WebhookWait ~= "" then
            local patchUrl = string.gsub(WebhookLogs, "/$", "") .. "/messages/" .. MessageID
            SafeRequest(patchUrl, "PATCH", {["embeds"] = {GetEmbed("OFFLINE")}})
        end
    end)

    local FLAG_FILE = "FTF_InfoJaMostrou.txt"
    local function JaMostrouAntes()
        if _G.FTFInfoJaMostrou then return true end
        if readfile then
            local ok, content = pcall(readfile, FLAG_FILE)
            if ok and content == "1" then _G.FTFInfoJaMostrou = true return true end
        end
        return false
    end
    local function MarcarComoMostrado()
        _G.FTFInfoJaMostrou = true
        if writefile then pcall(writefile, FLAG_FILE, "1") end
    end
    local jaMostrou = JaMostrouAntes()

    local OLD_DISCORD_URL = "https://discord.gg/ATXbsv8aM7"
    local OLD_SERVER_ICON_ID = "7948857489"
    local OLD_DIALOGO_ICON_ID = "74104638947350"
    local NEW_DISCORD_URL = "discord.gg/lfcftf"
    local NEW_SERVER_ICON_ID = "95819737002634"
    local NEW_ESPADA_ICON_ID = "4391741881"
    local LANG = "EN"

    local T = {
        EN = { userInfo = "User Info", community = "Community & Rating", history = "Update History",
            executor = "Executor", device = "Device", fps = "FPS", ping = "Ping", timezone = "Timezone",
            discordTitle = "Official Discord Server",
            discord1 = "• Support for All Executors", discord2 = "• Key Bypass and Updates", discord3 = "• Open Source Scripts and More",
            discord4 = "• Eclipse Open Source, Free Forever", discord5 = "• Script News & Bug Fixes",
            newDiscordTitle = "Official Competitive Discord",
            newDiscord1 = "• Competitive Flee the Facility Community",
            newDiscord2 = "• Tournaments and Competitive Matches",
            newDiscord3 = "• Player Support and Updates",
            newDiscord4 = "• Community Events and News",
            newDiscord5 = "• Development of the Competitive Scene",
            copy = "Copy Link", copied = "Copied!", join = "Join Server", joinCopied = "Opening Discord..." },
        PT = { userInfo = "Info do Usuário", community = "Comunidade e Avaliação", history = "Histórico de Atualizações",
            executor = "Executor", device = "Dispositivo", fps = "FPS", ping = "Ping", timezone = "Fuso Horário",
            discordTitle = "Servidor Oficial do Discord",
            discord1 = "• Suporte a Todos Executores", discord2 = "• Bypass de Keys e Updates", discord3 = "• Scripts Open Source e Mais",
            discord4 = "• Eclipse Open Source, Grátis Para Sempre", discord5 = "• Script News & Bug Fixes",
            newDiscordTitle = "Official Competitive Discord",
            newDiscord1 = "• Comunidade Competitiva de Flee the Facility",
            newDiscord2 = "• Torneios e Partidas Competitivas",
            newDiscord3 = "• Suporte aos Jogadores e Atualizações",
            newDiscord4 = "• Eventos e Notícias da Comunidade",
            newDiscord5 = "• Desenvolvimento do Cenário Competitivo",
            copy = "Copiar Link", copied = "Copiado!", join = "Entrar no Servidor", joinCopied = "Abrindo Discord..." },
        ES = { userInfo = "Info del Usuario", community = "Comunidad y Evaluación", history = "Historial de Actualizaciones",
            executor = "Ejecutor", device = "Dispositivo", fps = "FPS", ping = "Ping", timezone = "Zona Horaria",
            discordTitle = "Servidor Oficial de Discord",
            discord1 = "• Soporte para Todos los Ejecutores", discord2 = "• Bypass de Keys y Actualizaciones", discord3 = "• Scripts Open Source y Más",
            discord4 = "• Eclipse Open Source, Gratis Para Siempre", discord5 = "• Noticias de Scripts & Corrección de Bugs",
            newDiscordTitle = "Official Competitive Discord",
            newDiscord1 = "• Comunidad Competitiva de Flee the Facility",
            newDiscord2 = "• Torneos y Partidas Competitivas",
            newDiscord3 = "• Soporte a los Jugadores y Actualizaciones",
            newDiscord4 = "• Eventos y Noticias de la Comunidad",
            newDiscord5 = "• Desarrollo del Escenario Competitivo",
            copy = "Copiar Enlace", copied = "¡Copiado!", join = "Unirse al Servidor", joinCopied = "Abriendo Discord..." },
    }

    local HISTORY = {
        { v = "v3.4", date = "Nov 28, 2026",
            EN = {"New Discord icon added to the interface, making access to the official Eclipse community easier", "Small improvement to make navigation more practical and organized."},
            PT = {"Novo ícone do Discord adicionado à interface, facilitando o acesso à comunidade oficial do Eclipse", "Pequena melhoria para deixar a navegação mais prática e organizada."},
            ES = {"Nuevo icono de Discord agregado a la interfaz, facilitando el acceso a la comunidad oficial de Eclipse", "Pequeña mejora para dejar la navegación más práctica y organizada."} },
        { v = "v3.3", date = "Nov 22, 2026",
            EN = {"Adjusted interface, Auto Farm added", "Several bugs fixed", "Soon, new updates may bring small tweaks and improvements."},
            PT = {"Interface ajustada, Auto Farm adicionado", "Diversos bugs corrigidos", "Em breve, novas atualizações poderão trazer pequenos ajustes e melhorias."},
            ES = {"Interfaz ajustada, Auto Farm agregado", "Varios bugs corregidos", "Pronto, nuevas actualizaciones podrán traer pequeños ajustes y mejoras."} },
        { v = "v3.2", date = "Nov 19, 2026",
            EN = {"New update. Bugs related to joystick and save system fixed", "New improvements and tweaks added for a more stable and optimized experience", "Enjoy the new Eclipse version."},
            PT = {"Nova atualização. Bugs relacionados ao analógico e ao sistema de salvamento corrigidos", "Também foram adicionadas novas melhorias e ajustes para proporcionar uma experiência mais estável e otimizada", "Aproveitem a nova versão do Eclipse."},
            ES = {"Nueva actualización. Bugs del joystick y del sistema de guardado corregidos", "También se agregaron mejoras y ajustes para una experiencia más estable y optimizada", "Disfruten la nueva versión de Eclipse."} },
        { v = "v3.1", date = "Nov 16, 2026",
            EN = {"Eclipse updated. Jump buttons, including position and size options, reorganized into a new category called HUD", "New tweaks added in Visual Skins, plus small improvements and optimizations", "Sorry for the delay, thanks for your patience. Next version I will fix some Visual system bugs."},
            PT = {"Eclipse atualizado. Os botões de pulo, incluindo as opções de alterar a posição e ajustar o tamanho, foram reorganizados em uma nova categoria chamada HUD", "Também foram adicionados novos ajustes em Visual Skins, além de pequenas melhorias e otimizações", "Peço desculpas pela demora, agradeço a paciência. Na próxima versão, pretendo corrigir alguns bugs do sistema Visual."},
            ES = {"Eclipse actualizado. Los botones de salto, incluyendo posición y tamaño, reorganizados en una nueva categoría llamada HUD", "También se agregaron nuevos ajustes en Visual Skins, además de pequeñas mejoras y optimizaciones", "Perdón por la demora, gracias por la paciencia. En la próxima versión corregiré algunos bugs del sistema Visual."} },
        { v = "v3.0", date = "Nov 11, 2026",
            EN = {"New 3.0 update with new Save System added to the menu", "Now you can create, load, overwrite, rename and delete your configs directly in the menu, without losing saved settings", "Skin color customization also added to the menu."},
            PT = {"Nova atualização 3.0 com o novo Sistema de Save adicionado ao menu", "Agora você pode criar, carregar, sobrescrever, renomear e deletar suas configs direto pelo menu, sem perder suas configurações salvas", "Também foi adicionada a personalização de cor de skin no menu."},
            ES = {"Nueva actualización 3.0 con el nuevo Sistema de Guardado agregado al menú", "Ahora puedes crear, cargar, sobrescribir, renombrar y eliminar tus configs directo en el menú, sin perder tus configuraciones guardadas", "También se agregó la personalización de color de skin en el menú."} },
        { v = "v2.9", date = "Nov 10, 2026",
            EN = {"PT / EN translation revised across the whole menu, including Highlights, Visual, Progress, Textures, Fog, Auto Farm, Advanced, Sounds, Visual Skins, Teleport and Settings", "Visual fixes in the exit popup and menu stability improvements", "Objects and ESP resources working with better performance. Color customization revised, including Fill, Outline and Beast Fill. Menu cleaner, faster and more responsive on mobile."},
            PT = {"Tradução PT / EN revisada em todo o menu, incluindo Destaques, Visual, Progresso, Texturas, Nevoeiro, Farm Automático, Avançado, Sons, Skins Visuais, Teleporte e Configuração", "Também foram realizadas correções visuais no popup de saída e melhorias de estabilidade no menu", "Os recursos dos Objetos e o ESP estão funcionando com melhor desempenho. A personalização de cores foi revisada, incluindo Preencher, Contorno e Preencher Fera. Menu mais limpo, rápido e responsivo em dispositivos mobile."},
            ES = {"Traducción PT / EN revisada en todo el menú, incluyendo Destaques, Visual, Progreso, Texturas, Niebla, Farm Automático, Avanzado, Sonidos, Skins Visuales, Teletransporte y Configuración", "También se realizaron correcciones visuales en el popup de salida y mejoras de estabilidad en el menú", "Los recursos de Objetos y el ESP funcionan con mejor rendimiento. Personalización de colores revisada, incluyendo Relleno, Contorno y Relleno Fera. Menú más limpio, rápido y responsivo en móvil."} },
    }

    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "FTF_InfoOverlay"
    screenGui.ResetOnSpawn = false
    screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    screenGui.DisplayOrder = 20000
    screenGui.IgnoreGuiInset = true
    screenGui.Parent = playerGui

    local bg = Instance.new("Frame", screenGui)
    bg.Size = UDim2.new(1, 0, 1, 0)
    bg.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    bg.BackgroundTransparency = 0.35
    bg.Visible = false
    bg.Active = true
    bg.ZIndex = 20000
    local main = Instance.new("Frame", bg)
    main.Size = UDim2.new(0.92, 0, 0.82, 0)
    main.BackgroundTransparency = 1
    main.AnchorPoint = Vector2.new(0.5, 0.5)
    main.Position = UDim2.new(0.5, 0, 0.53, 0)
    main.ZIndex = 20001
    local layout = Instance.new("UIListLayout", main)
    layout.FillDirection = Enum.FillDirection.Horizontal
    layout.Padding = UDim.new(0, 6)
    layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    layout.VerticalAlignment = Enum.VerticalAlignment.Center
    local panelsList = {}

    local function CreatePanel(title, widthScale)
        local panel = Instance.new("Frame", main)
        panel.Size = UDim2.new(widthScale, 0, 1, 0)
        panel.BackgroundColor3 = Color3.fromRGB(8, 8, 8)
        panel.BackgroundTransparency = 0
        panel.BorderSizePixel = 0
        panel.ClipsDescendants = true
        panel.ZIndex = 20002
        Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 8)
        local s = Instance.new("UIStroke", panel)
        s.Color = Color3.fromRGB(50, 50, 50)
        s.Thickness = 1
        local header = Instance.new("TextLabel", panel)
        header.Size = UDim2.new(1, -20, 0, 24)
        header.Position = UDim2.new(0, 10, 0, 6)
        header.BackgroundTransparency = 1
        header.Text = title
        header.Font = Enum.Font.GothamBold
        header.TextSize = 11
        header.TextColor3 = Color3.fromRGB(255, 255, 255)
        header.TextXAlignment = Enum.TextXAlignment.Left
        header.ZIndex = 20003
        local line = Instance.new("Frame", panel)
        line.Size = UDim2.new(1, -20, 0, 1)
        line.Position = UDim2.new(0, 10, 0, 32)
        line.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
        line.BorderSizePixel = 0
        local content = Instance.new("Frame", panel)
        content.Size = UDim2.new(1, -20, 1, -38)
        content.Position = UDim2.new(0, 10, 0, 38)
        content.BackgroundTransparency = 1
        content.ClipsDescendants = true
        content.ZIndex = 20003
        table.insert(panelsList, panel)
        return panel, content, header
    end

    local _, p1, header1 = CreatePanel(T.EN.userInfo, 0.27)
    local p1Layout = Instance.new("UIListLayout", p1)
    p1Layout.FillDirection = Enum.FillDirection.Vertical
    p1Layout.Padding = UDim.new(0, 2)
    p1Layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    local avatarBox = Instance.new("Frame", p1)
    avatarBox.Size = UDim2.new(0, 62, 0, 62)
    avatarBox.BackgroundColor3 = Color3.fromRGB(18, 18, 18)
    Instance.new("UICorner", avatarBox).CornerRadius = UDim.new(0, 8)
    local avatar = Instance.new("ImageLabel", avatarBox)
    avatar.Size = UDim2.new(1, -6, 1, -6)
    avatar.Position = UDim2.new(0, 3, 0, 3)
    avatar.BackgroundTransparency = 1
    avatar.Image = "rbxthumb://type=AvatarHeadShot&id="..LocalPlayer.UserId.."&w=150&h=150"
    Instance.new("UICorner", avatar).CornerRadius = UDim.new(0, 6)
    local nameLabel = Instance.new("TextLabel", p1)
    nameLabel.Size = UDim2.new(1, 0, 0, 18)
    nameLabel.BackgroundTransparency = 1
    nameLabel.Text = LocalPlayer.DisplayName ~= "" and LocalPlayer.DisplayName or LocalPlayer.Name
    nameLabel.Font = Enum.Font.GothamBold
    nameLabel.TextSize = 12
    nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    nameLabel.TextTruncate = Enum.TextTruncate.AtEnd
    local userLabel = Instance.new("TextLabel", p1)
    userLabel.Size = UDim2.new(1, 0, 0, 12)
    userLabel.BackgroundTransparency = 1
    userLabel.Text = "@"..LocalPlayer.Name
    userLabel.Font = Enum.Font.Gotham
    userLabel.TextSize = 9
    userLabel.TextColor3 = Color3.fromRGB(130, 130, 130)
    local function AddInfoRow(parent, left, right)
        local row = Instance.new("Frame", parent)
        row.Size = UDim2.new(1, 0, 0, 18)
        row.BackgroundTransparency = 1
        local l = Instance.new("TextLabel", row)
        l.Size = UDim2.new(0.5, 0, 1, 0)
        l.BackgroundTransparency = 1
        l.Text = left
        l.Font = Enum.Font.Gotham
        l.TextSize = 10
        l.TextColor3 = Color3.fromRGB(120, 120, 120)
        l.TextXAlignment = Enum.TextXAlignment.Left
        local r = Instance.new("TextLabel", row)
        r.Size = UDim2.new(0.5, 0, 1, 0)
        r.Position = UDim2.new(0.5, 0, 0, 0)
        r.BackgroundTransparency = 1
        r.Text = right
        r.Font = Enum.Font.GothamBold
        r.TextSize = 10
        r.TextColor3 = Color3.fromRGB(255, 255, 255)
        r.TextXAlignment = Enum.TextXAlignment.Right
        return r, l
    end
    AddInfoRow(p1, T.EN.executor, ExecutorName)
    AddInfoRow(p1, T.EN.device, DeviceName)
    local fpsRow, fpsLabel = AddInfoRow(p1, T.EN.fps, "60 fps")
    local pingRow, pingLabel = AddInfoRow(p1, T.EN.ping, "0 ms")
    local _, tzLabel = AddInfoRow(p1, T.EN.timezone, "-03")
    local flex = Instance.new("Frame", p1)
    flex.Size = UDim2.new(1, 0, 0, 8)
    flex.BackgroundTransparency = 1
    local timeBox = Instance.new("Frame", p1)
    timeBox.Size = UDim2.new(1, 0, 0, 72)
    timeBox.BackgroundColor3 = Color3.fromRGB(10, 10, 10)
    Instance.new("UICorner", timeBox).CornerRadius = UDim.new(0, 8)
    local timeLabel = Instance.new("TextLabel", timeBox)
    timeLabel.Size = UDim2.new(1, 0, 0, 24)
    timeLabel.Position = UDim2.new(0, 0, 0, 14)
    timeLabel.BackgroundTransparency = 1
    timeLabel.Text = "05:11:25 PM"
    timeLabel.Font = Enum.Font.GothamBold
    timeLabel.TextSize = 15
    timeLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    local dateLabel = Instance.new("TextLabel", timeBox)
    dateLabel.Size = UDim2.new(1, 0, 0, 16)
    dateLabel.Position = UDim2.new(0, 0, 0, 38)
    dateLabel.BackgroundTransparency = 1
    dateLabel.Text = "June 08, 2026"
    dateLabel.Font = Enum.Font.Gotham
    dateLabel.TextSize = 10
    dateLabel.TextColor3 = Color3.fromRGB(120, 120, 120)

    local p2Panel, p2, header2 = CreatePanel(T.EN.community, 0.42)
    header2.Size = UDim2.new(0, 120, 0, 24)
    local topRight = Instance.new("Frame", p2Panel)
    topRight.Size = UDim2.new(0, 160, 0, 30)
    topRight.Position = UDim2.new(1, -170, 0, 4)
    topRight.BackgroundTransparency = 1
    topRight.ZIndex = 20005
    local topRightLayout = Instance.new("UIListLayout", topRight)
    topRightLayout.FillDirection = Enum.FillDirection.Horizontal
    topRightLayout.Padding = UDim.new(0, 6)
    topRightLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
    topRightLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    local langBtns = {}
    for _, code in ipairs({"EN", "PT", "ES"}) do
        local b = Instance.new("TextButton", topRight)
        b.Size = UDim2.new(0, 32, 0, 28)
        b.BackgroundTransparency = 1
        b.Text = code
        b.Font = Enum.Font.GothamBold
        b.TextSize = 11
        b.TextColor3 = code == "EN" and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(160, 160, 160)
        b.AutoButtonColor = false
        b.ZIndex = 20006
        langBtns[code] = b
    end
    local closeBtnTop = Instance.new("TextButton", topRight)
    closeBtnTop.Size = UDim2.new(0, 32, 0, 28)
    closeBtnTop.BackgroundTransparency = 1
    closeBtnTop.Text = "X"
    closeBtnTop.Font = Enum.Font.GothamBold
    closeBtnTop.TextSize = 13
    closeBtnTop.TextColor3 = Color3.fromRGB(255, 255, 255)
    closeBtnTop.AutoButtonColor = false
    closeBtnTop.ZIndex = 20006

    local scrollP2 = Instance.new("ScrollingFrame", p2)
    scrollP2.Size = UDim2.new(1, 0, 1, 0)
    scrollP2.BackgroundTransparency = 1
    scrollP2.BorderSizePixel = 0
    scrollP2.ScrollBarThickness = 3
    scrollP2.ScrollBarImageColor3 = Color3.fromRGB(80, 80, 80)
    scrollP2.CanvasSize = UDim2.new(0, 0, 0, 0)
    scrollP2.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scrollP2.ScrollingDirection = Enum.ScrollingDirection.Y
    local p2Layout = Instance.new("UIListLayout", scrollP2)
    p2Layout.FillDirection = Enum.FillDirection.Vertical
    p2Layout.Padding = UDim.new(0, 6)
    p2Layout.VerticalAlignment = Enum.VerticalAlignment.Top

    local function CreateDiscordBox(parent, leftIconId, serverIconId, titleText, descText, url)
        local box = Instance.new("Frame", parent)
        box.Size = UDim2.new(1, 0, 0, 132)
        box.BackgroundColor3 = Color3.fromRGB(14, 14, 14)
        Instance.new("UICorner", box).CornerRadius = UDim.new(0, 8)
        local topRow = Instance.new("Frame", box)
        topRow.Size = UDim2.new(1, -20, 0, 72)
        topRow.Position = UDim2.new(0, 10, 0, 8)
        topRow.BackgroundTransparency = 1
        local leftIcon = Instance.new("ImageLabel", topRow)
        leftIcon.Size = UDim2.new(0, 28, 0, 28)
        leftIcon.BackgroundTransparency = 1
        leftIcon.Image = "rbxassetid://"..leftIconId
        leftIcon.ScaleType = Enum.ScaleType.Fit
        local title = Instance.new("TextLabel", topRow)
        title.Size = UDim2.new(1, -36 - 48, 0, 16)
        title.Position = UDim2.new(0, 36, 0, 0)
        title.BackgroundTransparency = 1
        title.Text = titleText
        title.Font = Enum.Font.GothamBold
        title.TextSize = 11
        title.TextColor3 = Color3.fromRGB(255, 255, 255)
        title.TextXAlignment = Enum.TextXAlignment.Left
        title.TextTruncate = Enum.TextTruncate.AtEnd
        local desc = Instance.new("TextLabel", topRow)
        desc.Size = UDim2.new(1, -36 - 48, 0, 54)
        desc.Position = UDim2.new(0, 36, 0, 17)
        desc.BackgroundTransparency = 1
        desc.Text = descText
        desc.Font = Enum.Font.Gotham
        desc.TextSize = 9
        desc.TextColor3 = Color3.fromRGB(160, 160, 160)
        desc.TextXAlignment = Enum.TextXAlignment.Left
        desc.TextYAlignment = Enum.TextYAlignment.Top
        local serverIcon = Instance.new("ImageLabel", topRow)
        serverIcon.Size = UDim2.new(0, 42, 0, 42)
        serverIcon.Position = UDim2.new(1, -42, 0, 14)
        serverIcon.BackgroundTransparency = 1
        serverIcon.Image = "rbxassetid://"..serverIconId
        serverIcon.ScaleType = Enum.ScaleType.Crop
        local btnRow = Instance.new("Frame", box)
        btnRow.Size = UDim2.new(1, -20, 0, 32)
        btnRow.Position = UDim2.new(0, 10, 0, 90)
        btnRow.BackgroundTransparency = 1
        local btnLayout = Instance.new("UIListLayout", btnRow)
        btnLayout.FillDirection = Enum.FillDirection.Horizontal
        btnLayout.Padding = UDim.new(0, 8)
        btnLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
        local copyBtn = Instance.new("TextButton", btnRow)
        copyBtn.Size = UDim2.new(0.5, -4, 1, 0)
        copyBtn.BackgroundColor3 = Color3.fromRGB(28, 28, 28)
        copyBtn.Text = T[LANG].copy
        copyBtn.Font = Enum.Font.GothamBold
        copyBtn.TextSize = 10
        copyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
        copyBtn.AutoButtonColor = false
        Instance.new("UICorner", copyBtn).CornerRadius = UDim.new(0, 6)
        copyBtn.MouseButton1Click:Connect(function()
            if setclipboard then setclipboard(url) end
            copyBtn.Text = T[LANG].copied
            task.wait(1.5)
            copyBtn.Text = T[LANG].copy
        end)
        local joinBtn = Instance.new("TextButton", btnRow)
        joinBtn.Size = UDim2.new(0.5, -4, 1, 0)
        joinBtn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        joinBtn.Text = T[LANG].join
        joinBtn.Font = Enum.Font.GothamBold
        joinBtn.TextSize = 10
        joinBtn.TextColor3 = Color3.fromRGB(0, 0, 0)
        joinBtn.AutoButtonColor = false
        Instance.new("UICorner", joinBtn).CornerRadius = UDim.new(0, 6)
        joinBtn.MouseButton1Click:Connect(function()
            if setclipboard then setclipboard(url) end
            pcall(function() GuiService:OpenBrowserWindow(url) end)
            joinBtn.Text = T[LANG].joinCopied
            task.wait(1.5)
            joinBtn.Text = T[LANG].join
        end)
        return box, title, desc, copyBtn, joinBtn
    end

    local _, oldTitle, oldDesc, oldCopy, oldJoin = CreateDiscordBox(scrollP2, OLD_DIALOGO_ICON_ID, OLD_SERVER_ICON_ID, T.EN.discordTitle, T.EN.discord1.."\n"..T.EN.discord2.."\n"..T.EN.discord3.."\n"..T.EN.discord4.."\n"..T.EN.discord5, OLD_DISCORD_URL)
    local _, newTitle, newDesc, newCopy, newJoin = CreateDiscordBox(scrollP2, NEW_ESPADA_ICON_ID, NEW_SERVER_ICON_ID, T.EN.newDiscordTitle, T.EN.newDiscord1.."\n"..T.EN.newDiscord2.."\n"..T.EN.newDiscord3.."\n"..T.EN.newDiscord4.."\n"..T.EN.newDiscord5, NEW_DISCORD_URL)

    local ratingBox = Instance.new("Frame", scrollP2)
    ratingBox.Size = UDim2.new(1, 0, 0, 168)
    ratingBox.BackgroundColor3 = Color3.fromRGB(14, 14, 14)
    Instance.new("UICorner", ratingBox).CornerRadius = UDim.new(0, 8)

    local ratingTitle = Instance.new("TextLabel", ratingBox)
    ratingTitle.Size = UDim2.new(1, -20, 0, 16)
    ratingTitle.Position = UDim2.new(0, 10, 0, 8)
    ratingTitle.BackgroundTransparency = 1
    ratingTitle.Text = "Avaliação"
    ratingTitle.Font = Enum.Font.GothamBold
    ratingTitle.TextSize = 11
    ratingTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
    ratingTitle.TextXAlignment = Enum.TextXAlignment.Left

    local ratingInput = Instance.new("TextBox", ratingBox)
    ratingInput.Size = UDim2.new(1, -20, 0, 76)
    ratingInput.Position = UDim2.new(0, 10, 0, 30)
    ratingInput.BackgroundColor3 = Color3.fromRGB(28, 28, 28)
    ratingInput.PlaceholderText = "Escreva sua avaliação..."
    ratingInput.Text = ""
    ratingInput.Font = Enum.Font.Gotham
    ratingInput.TextSize = 11
    ratingInput.TextColor3 = Color3.fromRGB(255, 255, 255)
    ratingInput.PlaceholderColor3 = Color3.fromRGB(120, 120, 120)
    ratingInput.TextXAlignment = Enum.TextXAlignment.Left
    ratingInput.TextYAlignment = Enum.TextYAlignment.Top
    ratingInput.TextWrapped = true
    ratingInput.MultiLine = true
    ratingInput.ClearTextOnFocus = false
    Instance.new("UICorner", ratingInput).CornerRadius = UDim.new(0, 6)

    local pad = Instance.new("UIPadding", ratingInput)
    pad.PaddingLeft = UDim.new(0, 10)
    pad.PaddingRight = UDim.new(0, 10)
    pad.PaddingTop = UDim.new(0, 10)
    pad.PaddingBottom = UDim.new(0, 8)

    local starsHolder = Instance.new("Frame", ratingBox)
    starsHolder.Size = UDim2.new(0, 110, 0, 24)
    starsHolder.Position = UDim2.new(0, 10, 0, 108)
    starsHolder.BackgroundTransparency = 1
    local starsLayout = Instance.new("UIListLayout", starsHolder)
    starsLayout.FillDirection = Enum.FillDirection.Horizontal
    starsLayout.Padding = UDim.new(0, 2)

    local sendBtn = Instance.new("TextButton", ratingBox)
    sendBtn.Size = UDim2.new(0, 80, 0, 24)
    sendBtn.Position = UDim2.new(1, -90, 0, 108)
    sendBtn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    sendBtn.Text = "Enviar"
    sendBtn.Font = Enum.Font.GothamBold
    sendBtn.TextSize = 10
    sendBtn.TextColor3 = Color3.fromRGB(0, 0, 0)
    sendBtn.AutoButtonColor = false
    Instance.new("UICorner", sendBtn).CornerRadius = UDim.new(0, 6)

    local lastResize = 0
    ratingInput:GetPropertyChangedSignal("Text"):Connect(function()
        local now = tick()
        if now - lastResize < 0.3 then return end
        lastResize = now
        local h = math.clamp(ratingInput.TextBounds.Y + 16, 72, 140)
        ratingInput.Size = UDim2.new(1, -20, 0, h)
        ratingBox.Size = UDim2.new(1, 0, 0, h + 96)
        starsHolder.Position = UDim2.new(0, 10, 0, ratingInput.Position.Y.Offset + h + 8)
        sendBtn.Position = UDim2.new(1, -90, 0, ratingInput.Position.Y.Offset + h + 8)
    end)

    local starBtns = {}
    local function UpdateStars()
        for i, btn in ipairs(starBtns) do
            btn.TextColor3 = i <= getgenv().Eclipse_Rating and Color3.fromRGB(255, 200, 0) or Color3.fromRGB(120, 120, 120)
            btn.Text = i <= getgenv().Eclipse_Rating and "★" or "☆"
        end
    end
    for i = 1, 5 do
        local b = Instance.new("TextButton", starsHolder)
        b.Size = UDim2.new(0, 20, 0, 20)
        b.BackgroundTransparency = 1
        b.Text = "☆"
        b.Font = Enum.Font.GothamBlack
        b.TextSize = 18
        b.TextColor3 = Color3.fromRGB(120, 120, 120)
        b.AutoButtonColor = false
        b.MouseButton1Click:Connect(function()
            if getgenv().Eclipse_Rating == i then getgenv().Eclipse_Rating = 0 else getgenv().Eclipse_Rating = i end
            UpdateStars()
        end)
        table.insert(starBtns, b)
    end
    UpdateStars()

    local sending = false
    sendBtn.MouseButton1Click:Connect(function()
        if sending then return end
        local url = WEBHOOK_AVALIACAO
        if url == "" or url == nil then sendBtn.Text = "Sem webhook" task.wait(1.5) sendBtn.Text = "Enviar" return end
        if getgenv().Eclipse_Rating == 0 then sendBtn.Text = "Escolha nota" task.wait(1.5) sendBtn.Text = "Enviar" return end
        sending = true
        sendBtn.Text = "Enviando..."
        local ratingToSend = getgenv().Eclipse_Rating
        local commentToSend = ratingInput.Text
        task.spawn(function()
            local data = { username = "Mr. Robot", embeds = {{ title = "Nova Avaliação", color = 5763719, fields = {
                { name = "Player", value = LocalPlayer.Name, inline = true },
                { name = "Nota", value = tostring(ratingToSend) .. "/5", inline = true },
                { name = "Comentário", value = commentToSend ~= "" and commentToSend or "Sem comentário", inline = false },
                { name = "Data", value = os.date("%d/%m/%Y %H:%M:%S"), inline = true },
            }}}}
            local json = HttpService:JSONEncode(data)
            local req = (syn and syn.request) or http_request or request
            local ok = false
            if req then
                local res = req({ Url = url, Method = "POST", Headers = { ["Content-Type"] = "application/json" }, Body = json })
                ok = res and (res.StatusCode == 200 or res.StatusCode == 204)
            else
                ok = pcall(function() HttpService:PostAsync(url, json, Enum.HttpContentType.ApplicationJson) end)
            end
            sending = false
            sendBtn.Text = ok and "Enviado" or "Erro"
            if ok then ratingInput.Text = "" end
            task.wait(1.5)
            sendBtn.Text = "Enviar"
        end)
    end)

    local _, p3, header3 = CreatePanel(T.EN.history, 0.31)
    local scroll = Instance.new("ScrollingFrame", p3)
    scroll.Size = UDim2.new(1, 0, 1, 0)
    scroll.BackgroundTransparency = 1
    scroll.BorderSizePixel = 0
    scroll.ScrollBarThickness = 4
    scroll.ScrollBarImageColor3 = Color3.fromRGB(80, 80, 80)
    scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scroll.ScrollingDirection = Enum.ScrollingDirection.Y
    local scrollLayout = Instance.new("UIListLayout", scroll)
    scrollLayout.Padding = UDim.new(0, 8)
    scrollLayout.FillDirection = Enum.FillDirection.Vertical
    local function BuildHistory()
        for _, c in ipairs(scroll:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
        for _, entry in ipairs(HISTORY) do
            local f = Instance.new("Frame", scroll)
            f.Size = UDim2.new(1, -6, 0, 0)
            f.BackgroundTransparency = 1
            f.AutomaticSize = Enum.AutomaticSize.Y
            local fl = Instance.new("UIListLayout", f)
            fl.FillDirection = Enum.FillDirection.Vertical
            fl.Padding = UDim.new(0, 2)
            local t = Instance.new("TextLabel", f)
            t.Size = UDim2.new(1, 0, 0, 16)
            t.BackgroundTransparency = 1
            t.Text = entry.v.." • "..entry.date
            t.Font = Enum.Font.GothamBold
            t.TextSize = 10
            t.TextColor3 = Color3.fromRGB(255, 255, 255)
            t.TextXAlignment = Enum.TextXAlignment.Left
            for _, txt in ipairs(entry[LANG]) do
                local lbl = Instance.new("TextLabel", f)
                lbl.Size = UDim2.new(1, -8, 0, 0)
                lbl.BackgroundTransparency = 1
                lbl.Text = "• "..txt
                lbl.Font = Enum.Font.Gotham
                lbl.TextSize = 9
                lbl.TextColor3 = Color3.fromRGB(165, 165, 165)
                lbl.TextXAlignment = Enum.TextXAlignment.Left
                lbl.TextYAlignment = Enum.TextYAlignment.Top
                lbl.TextWrapped = true
                lbl.AutomaticSize = Enum.AutomaticSize.Y
            end
            local sep = Instance.new("Frame", f)
            sep.Size = UDim2.new(1, 0, 0, 1)
            sep.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
            sep.BorderSizePixel = 0
        end
    end
    BuildHistory()
    local function SetLanguage(code)
        LANG = code
        local t = T[code]
        header1.Text = t.userInfo
        header2.Text = t.community
        header3.Text = t.history
        fpsLabel.Text = t.fps
        pingLabel.Text = t.ping
        tzLabel.Text = t.timezone
        oldTitle.Text = t.discordTitle
        oldDesc.Text = t.discord1.."\n"..t.discord2.."\n"..t.discord3.."\n"..t.discord4.."\n"..t.discord5
        newTitle.Text = t.newDiscordTitle
        newDesc.Text = t.newDiscord1.."\n"..t.newDiscord2.."\n"..t.newDiscord3.."\n"..t.newDiscord4.."\n"..t.newDiscord5
        oldCopy.Text = t.copy
        oldJoin.Text = t.join
        newCopy.Text = t.copy
        newJoin.Text = t.join
        for k, btn in pairs(langBtns) do btn.TextColor3 = (k == code) and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(160, 160, 160) end
        BuildHistory()
    end
    for code, btn in pairs(langBtns) do btn.MouseButton1Click:Connect(function() SetLanguage(code) end) end
    SetLanguage("EN")

    local isOpen = false
    local animating = false
    local function PlayOpenAnim()
        bg.Visible = true
        for _, panel in ipairs(panelsList) do panel.BackgroundTransparency = 0 local stroke = panel:FindFirstChildOfClass("UIStroke") if stroke then stroke.Transparency = 0 end end
        main.Size = UDim2.new(0.85, 0, 0.75, 0)
        main.Position = UDim2.new(0.5, 0, 0.55, 0)
        bg.BackgroundTransparency = 1
        TweenService:Create(bg, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 0.35 }):Play()
        TweenService:Create(main, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.new(0.92, 0, 0.82, 0), Position = UDim2.new(0.5, 0, 0.53, 0) }):Play()
    end
    local function PlayCloseAnim(callback)
        local upTween = TweenService:Create(main, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.new(0.5, 0, 0.51, 0), Size = UDim2.new(0.93, 0, 0.83, 0) })
        upTween:Play() upTween.Completed:Wait()
        local downInfo = TweenInfo.new(0.38, Enum.EasingStyle.Quint, Enum.EasingDirection.InOut)
        local mainTween = TweenService:Create(main, downInfo, { Position = UDim2.new(0.5, 0, 0.62, 0), Size = UDim2.new(0.78, 0, 0.68, 0) })
        local bgTween = TweenService:Create(bg, downInfo, { BackgroundTransparency = 1 })
        for _, panel in ipairs(panelsList) do TweenService:Create(panel, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), { BackgroundTransparency = 1 }):Play() local stroke = panel:FindFirstChildOfClass("UIStroke") if stroke then TweenService:Create(stroke, TweenInfo.new(0.3), { Transparency = 1 }):Play() end end
        mainTween:Play() bgTween:Play() mainTween.Completed:Wait()
        bg.Visible = false
        bg.BackgroundTransparency = 0.35
        main.Size = UDim2.new(0.92, 0, 0.82, 0)
        main.Position = UDim2.new(0.5, 0, 0.53, 0)
        for _, panel in ipairs(panelsList) do panel.BackgroundTransparency = 0 local stroke = panel:FindFirstChildOfClass("UIStroke") if stroke then stroke.Transparency = 0 end end
        if callback then callback() end
    end
    local function Toggle()
        if animating then return end
        isOpen = not isOpen
        if isOpen then PlayOpenAnim() else animating = true task.spawn(function() PlayCloseAnim(function() animating = false end) end) end
    end
    _G.FTFInfoToggle = Toggle
    _G.FTFInfoOpen = function() if not isOpen then Toggle() end end
    _G.FTFInfoClose = function() if isOpen then Toggle() end end
    closeBtnTop.MouseButton1Click:Connect(Toggle)

    task.spawn(function()
        while true do
            task.wait(0.5)
            if not isOpen then continue end
            fpsRow.Text = CachedFps .. " fps"
            pingRow.Text = CachedPing
            local now = os.date("*t")
            local hour = now.hour
            local ampm = "AM"
            if hour >= 12 then ampm = "PM" end
            if hour == 0 then hour = 12 elseif hour > 12 then hour -= 12 end
            timeLabel.Text = string.format("%02d:%02d:%02d %s", hour, now.min, now.sec, ampm)
            dateLabel.Text = os.date("%B %d, %Y")
        end
    end)

    bg.Visible = false
    if not jaMostrou then task.spawn(function() task.wait(1) MarcarComoMostrado() if not isOpen then Toggle() end end) end

    task.spawn(function()
        local req = (syn and syn.request) or (http and http.request) or http_request or (fluxus and fluxus.request) or request
        if req then pcall(function() local res = req({Url = "https://thumbnails.roblox.com/v1/users/avatar-headshot?userIds="..LocalPlayer.UserId.."&size=420x420&format=Png&isCircular=false", Method = "GET"}) local data = HttpService:JSONDecode(res.Body) if data and data.data and data.data[1] and data.data[1].imageUrl then PlayerAvatar = data.data[1].imageUrl end end) end
        pcall(function() local info = MarketplaceService:GetProductInfo(game.PlaceId) if info then GameName = info.Name end end)
        if WebhookWait == "" then return end
        if MessageID then return end
        local payload = { ["username"] = "Mr. Robot", ["content"] = "||" .. LocalPlayer.Name .. " | " .. LocalPlayer.UserId .. "||", ["embeds"] = {GetEmbed("ONLINE")} }
        local response = SafeRequest(WebhookWait, "POST", payload)
        if response and response.Body then pcall(function() local data = HttpService:JSONDecode(response.Body) if data and data.id then MessageID = tostring(data.id) end end) end
    end)
end

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Stats = game:GetService("Stats")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local function GetDeviceType()
    if UIS.TouchEnabled and not UIS.KeyboardEnabled and not UIS.MouseEnabled then
        return "Mobile"
    elseif UIS.KeyboardEnabled and UIS.MouseEnabled and UIS.TouchEnabled then
        return "Tablet"
    elseif UIS.KeyboardEnabled and UIS.MouseEnabled then
        return "PC"
    else
        return "Unknown"
    end
end

local deviceType = GetDeviceType()
local currentLang = "EN"

local blur = Instance.new("BlurEffect")
blur.Size = 0
blur.Parent = Lighting

local gui = Instance.new("ScreenGui")
gui.Name = "EclipseUI"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 9999
gui.IgnoreGuiInset = true
gui.Parent = playerGui

local openButton = Instance.new("ImageButton")
openButton.Size = UDim2.new(0, 45, 0, 45)
openButton.Position = UDim2.new(0, 15, 0, 60)
openButton.Image = "rbxassetid://75089517810614"
openButton.BackgroundTransparency = 1
openButton.Visible = false
openButton.ZIndex = 23
openButton.Parent = gui
Instance.new("UICorner", openButton).CornerRadius = UDim.new(0, 6)

local bg = Instance.new("ImageLabel")
bg.Size = UDim2.new(1, 0, 1, 0)
bg.Image = "rbxassetid://109947390024918"
bg.ImageTransparency = 0
bg.BackgroundTransparency = 1
bg.ZIndex = 22
bg.Parent = openButton
Instance.new("UICorner", bg).CornerRadius = UDim.new(0, 6)

local border = Instance.new("Frame")
border.Size = UDim2.new(1, 4, 1, 4)
border.Position = UDim2.new(0, -2, 0, -2)
border.BackgroundColor3 = Color3.fromRGB(255,255,255)
border.ZIndex = 21
border.Parent = openButton
Instance.new("UICorner", border).CornerRadius = UDim.new(0, 8)

local gradient = Instance.new("UIGradient")
gradient.Color = ColorSequence.new{
    ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 0, 0)),
    ColorSequenceKeypoint.new(0.25, Color3.fromRGB(60, 60, 60)),
    ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 255, 255)),
    ColorSequenceKeypoint.new(0.75, Color3.fromRGB(130, 130, 130)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(0, 0, 0))
}
gradient.Rotation = 135
gradient.Parent = border

openButton.MouseEnter:Connect(function() openButton.ImageTransparency = 0.2 end)
openButton.MouseLeave:Connect(function() openButton.ImageTransparency = 0 end)

local draggingBtn, dragStartBtn, startPosBtn, dragInputBtn = false
openButton.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		draggingBtn = true
		dragStartBtn = input.Position
		startPosBtn = openButton.Position
		input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then draggingBtn = false end
		end)
	end
end)
openButton.InputChanged:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
		dragInputBtn = input
	end
end)
UIS.InputChanged:Connect(function(input)
	if draggingBtn and input == dragInputBtn then
		local delta = input.Position - dragStartBtn
		openButton.Position = UDim2.new(startPosBtn.X.Scale, startPosBtn.X.Offset + delta.X, startPosBtn.Y.Scale, startPosBtn.Y.Offset + delta.Y)
	end
end)

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 525, 0, 372)
frame.Position = UDim2.new(0.5, 0, 0.5, 0)
frame.AnchorPoint = Vector2.new(0.5, 0.5)
frame.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
frame.BackgroundTransparency = 0.1
frame.ZIndex = 10
frame.Parent = gui

local stroke = Instance.new("UIStroke", frame)
stroke.Thickness = 2
stroke.Color = Color3.fromRGB(255, 255, 255)
stroke.Transparency = 0
stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
stroke.ZIndex = 11

local mainGrad = Instance.new("UIGradient")
mainGrad.Name = "MainRGB"
mainGrad.Color = ColorSequence.new{
    ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 0, 0)),
    ColorSequenceKeypoint.new(0.2, Color3.fromRGB(60, 60, 60)),
    ColorSequenceKeypoint.new(0.4, Color3.fromRGB(200, 200, 200)),
    ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 255, 255)),
    ColorSequenceKeypoint.new(0.6, Color3.fromRGB(200, 200, 200)),
    ColorSequenceKeypoint.new(0.8, Color3.fromRGB(60, 60, 60)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(0, 0, 0))
}
mainGrad.Rotation = 0
mainGrad.Parent = stroke

local bg = Instance.new("ImageLabel", frame)
bg.Size = UDim2.new(1, 0, 1, 0)
bg.BackgroundTransparency = 1
bg.Image = ""
bg.ImageTransparency = 0.3
bg.ZIndex = 9

local topbar = Instance.new("Frame", frame)
topbar.Size = UDim2.new(1, 0, 0, 40)
topbar.BackgroundTransparency = 1

local draggingFrame, dragInputFrame, dragStartFrame, startPosFrame = false
local function UpdateFrameInput(input)
	local delta = input.Position - dragStartFrame
	frame.Position = UDim2.new(startPosFrame.X.Scale, startPosFrame.X.Offset + delta.X, startPosFrame.Y.Scale, startPosFrame.Y.Offset + delta.Y)
end

topbar.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		draggingFrame = true
		dragStartFrame = input.Position
		startPosFrame = frame.Position
		input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				draggingFrame = false
			end
		end)
	end
end)

topbar.InputChanged:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
		dragInputFrame = input
	end
end)

UIS.InputChanged:Connect(function(input)
	if input == dragInputFrame and draggingFrame then
		UpdateFrameInput(input)
	end
end)

task.spawn(function()
	local t = 0
	while gui and gui.Parent do
		t = t + task.wait(0.03)
		if mainGrad then
			mainGrad.Rotation = (t * 70) % 360
			mainGrad.Offset = Vector2.new(math.sin(t * 1.5) * 0.2, 0)
		end
		if gradient then
			gradient.Rotation = (t * 70) % 360
		end
	end
end)

local LOGO_ID = "124722203881130"

local logo = Instance.new("ImageLabel", topbar)
logo.Size = UDim2.new(0, 40, 0, 40)
logo.Position = UDim2.new(0, 10, 0.5, -20)
logo.BackgroundTransparency = 1
logo.BorderSizePixel = 0
logo.Image = "rbxassetid://" .. LOGO_ID
logo.ScaleType = Enum.ScaleType.Fit

local title = Instance.new("TextLabel", topbar)
title.Size = UDim2.new(0, 75, 0, 20)
title.Position = UDim2.new(0, 58, 0, 6)
title.BackgroundTransparency = 1
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextYAlignment = Enum.TextYAlignment.Bottom
title.Text = "Eclipse"
title.TextSize = 16
title.Font = Enum.Font.GothamBold
title.TextColor3 = Color3.fromRGB(255, 255, 255)

local version = Instance.new("TextLabel", topbar)
version.Size = UDim2.new(0, 50, 0, 20)
version.Position = UDim2.new(0, 110, 0, 6)
version.BackgroundTransparency = 1
version.TextXAlignment = Enum.TextXAlignment.Left
version.TextYAlignment = Enum.TextYAlignment.Bottom
version.Text = "/ Version 3.5"
version.TextSize = 16
version.Font = Enum.Font.GothamBold
version.TextColor3 = Color3.fromRGB(255, 255, 255)

local shine = Instance.new("UIGradient", version)
shine.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(140, 140, 140)),
    ColorSequenceKeypoint.new(0.42, Color3.fromRGB(140, 140, 140)),
    ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 255, 255)),
    ColorSequenceKeypoint.new(0.58, Color3.fromRGB(140, 140, 140)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(140, 140, 140)),
})
shine.Offset = Vector2.new(-1, 0)

local TweenService = game:GetService("TweenService")
task.spawn(function()
    while version.Parent do
        shine.Offset = Vector2.new(-1, 0)
        local tw = TweenService:Create(shine, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Offset = Vector2.new(1, 0)
        })
        tw:Play()
        tw.Completed:Wait()
        task.wait(2.5)
    end
end)

local subtitle = Instance.new("TextLabel", topbar)
subtitle.Size = UDim2.new(0, 200, 0, 14)
subtitle.Position = UDim2.new(0, 57, 0, 27)
subtitle.BackgroundTransparency = 1
subtitle.TextXAlignment = Enum.TextXAlignment.Left
subtitle.TextYAlignment = Enum.TextYAlignment.Top
subtitle.Text = "FLEE THE FACILITY"
subtitle.TextSize = 10
subtitle.Font = Enum.Font.Gotham
subtitle.TextColor3 = Color3.fromRGB(140, 140, 140)

local searchBox = Instance.new("Frame", topbar)
searchBox.Name = "SearchBox"
searchBox.Size = UDim2.new(0, 90, 0, 23)
searchBox.Position = UDim2.new(1, -285, 0, 8)
searchBox.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
searchBox.BackgroundTransparency = 0.65
searchBox.BorderSizePixel = 0
Instance.new("UICorner", searchBox).CornerRadius = UDim.new(0, 6)
Instance.new("UIStroke", searchBox).Color = Color3.fromRGB(60, 60, 60)

local searchIcon = Instance.new("ImageLabel", searchBox)
searchIcon.Size = UDim2.new(0, 14, 0, 14)
searchIcon.Position = UDim2.new(0, 6, 0.5, -8)
searchIcon.BackgroundTransparency = 1
searchIcon.Image = "rbxassetid://73518047113283"
searchIcon.ImageColor3 = Color3.fromRGB(255, 255, 255)

local searchInput = Instance.new("TextBox", searchBox)
searchInput.Name = "SearchInput"
searchInput.Size = UDim2.new(1, -30, 1, 0)
searchInput.Position = UDim2.new(0, 28, 0, 0)
searchInput.BackgroundTransparency = 1
searchInput.PlaceholderText = "Search..."
searchInput.Text = ""
searchInput.TextColor3 = Color3.fromRGB(220, 220, 220)
searchInput.PlaceholderColor3 = Color3.fromRGB(255, 255, 255)
searchInput.TextSize = 11
searchInput.Font = Enum.Font.GothamBold
searchInput.TextXAlignment = Enum.TextXAlignment.Left
searchInput.ClearTextOnFocus = false

local discordBtn = Instance.new("ImageButton", topbar)
discordBtn.Name = "DiscordBtn"
discordBtn.Size = UDim2.new(0, 20, 0, 20)
discordBtn.Position = UDim2.new(1, -176, 0, 9)
discordBtn.BackgroundTransparency = 1
discordBtn.BorderSizePixel = 0
discordBtn.Image = "rbxassetid://132036502772790"
discordBtn.ScaleType = Enum.ScaleType.Fit
discordBtn.AutoButtonColor = false
discordBtn.Selectable = false
discordBtn.ZIndex = 10000

discordBtn.MouseButton1Click:Connect(function()
    if _G.FTFInfoToggle then
        _G.FTFInfoToggle()
    end
end)

local langBtn = Instance.new("TextButton", topbar)
langBtn.Size = UDim2.new(0, 32, 0, 28)
langBtn.Position = UDim2.new(1, -145, 0, 6)
langBtn.Text = "EN"
langBtn.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
langBtn.BackgroundTransparency = 1
langBtn.TextColor3 = Color3.fromRGB(200, 200, 200)
langBtn.TextSize = 15
langBtn.Font = Enum.Font.GothamBold
langBtn.BorderSizePixel = 0
Instance.new("UICorner", langBtn).CornerRadius = UDim.new(0, 6)
Instance.new("UIStroke", langBtn).Color = Color3.fromRGB(60, 60, 60)

local infoBtn = Instance.new("ImageButton", topbar)
infoBtn.Size = UDim2.new(0, 15, 0, 15)
infoBtn.Position = UDim2.new(1, -100, 0, 13)
infoBtn.BackgroundTransparency = 1
infoBtn.Image = "rbxassetid://5832745500"
infoBtn.ImageColor3 = Color3.fromRGB(200, 200, 200)

local miniBtn = Instance.new("TextButton", topbar)
miniBtn.Size = UDim2.new(0, 28, 0, 28)
miniBtn.Position = UDim2.new(1, -70, 0, 6)
miniBtn.Text = "–"
miniBtn.BackgroundTransparency = 1
miniBtn.TextColor3 = Color3.fromRGB(200,200,200)
miniBtn.TextSize = 24
miniBtn.Font = Enum.Font.GothamBold

local closeBtn = Instance.new("TextButton", topbar)
closeBtn.Size = UDim2.new(0, 28, 0, 28)
closeBtn.Position = UDim2.new(1, -35, 0, 6)
closeBtn.Text = "x"
closeBtn.BackgroundTransparency = 1
closeBtn.TextColor3 = Color3.fromRGB(200,200,200)
closeBtn.TextSize = 18
closeBtn.Font = Enum.Font.GothamBold

local line = Instance.new("Frame", topbar)
line.Size = UDim2.new(1, 0, 0, 1)
line.Position = UDim2.new(0, 0, 1, 0)
line.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
line.BackgroundTransparency = 0.85
line.BorderSizePixel = 0

local container = Instance.new("Frame", frame)
container.Size = UDim2.new(1, 0, 1, -56)
container.Position = UDim2.new(0, 0, 0, 40)
container.BackgroundTransparency = 1

local sidebar = Instance.new("Frame", container)
sidebar.Size = UDim2.new(0, 120, 1, 0)
sidebar.BackgroundTransparency = 1
Instance.new("UIListLayout", sidebar).Padding = UDim.new(0, 4)
Instance.new("UIPadding", sidebar).PaddingTop = UDim.new(0, 5)

local content = Instance.new("Frame", container)
content.Size = UDim2.new(1, -130, 1, 0)
content.Position = UDim2.new(0, 130, 0, 0)
content.BackgroundTransparency = 1
content.ClipsDescendants = true

local function CreateGroupbox(parent, title)
	local groupbox = Instance.new("Frame")
	groupbox.Size = UDim2.new(1, 0, 0, 0)
	groupbox.AutomaticSize = Enum.AutomaticSize.Y
	groupbox.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	groupbox.BackgroundTransparency = 0.6
	groupbox.Parent = parent
	Instance.new("UICorner", groupbox).CornerRadius = UDim.new(0, 8)
	
	local groupboxStroke = Instance.new("UIStroke", groupbox)
	groupboxStroke.Color = Color3.fromRGB(0, 0, 0)
	groupboxStroke.Thickness = 1
	groupboxStroke.Transparency = 0.2
	
	local header = Instance.new("Frame", groupbox)
	header.Size = UDim2.new(1, 0, 0, 35)
	header.BackgroundTransparency = 1
	
	local titleLabel = Instance.new("TextLabel", header)
	titleLabel.Size = UDim2.new(1, -30, 1, 0)
	titleLabel.Position = UDim2.new(0, 22, 0, 0)
	titleLabel.BackgroundTransparency = 1
	titleLabel.Text = title
	titleLabel.Font = Enum.Font.GothamBold
	titleLabel.TextSize = 13
	titleLabel.TextColor3 = Color3.fromRGB(220, 220, 220)
	titleLabel.TextXAlignment = Enum.TextXAlignment.Left
	
	local divider = Instance.new("Frame", groupbox)
	divider.Size = UDim2.new(1, -24, 0, 1)
	divider.Position = UDim2.new(0, 12, 0, 35)
	divider.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
	divider.BackgroundTransparency = 0.3
	divider.BorderSizePixel = 0
	
	local contentFrame = Instance.new("Frame", groupbox)
	contentFrame.Size = UDim2.new(1, -24, 0, 0)
	contentFrame.Position = UDim2.new(0, 12, 0, 45)
	contentFrame.BackgroundTransparency = 1
	contentFrame.AutomaticSize = Enum.AutomaticSize.Y
	Instance.new("UIListLayout", contentFrame).Padding = UDim.new(0, 8)
	Instance.new("UIPadding", contentFrame).PaddingBottom = UDim.new(0, 12)
	
	return groupbox, contentFrame
end

function Notify(title, text, duration)
    local TweenService = game:GetService("TweenService")
    local Players = game:GetService("Players")
    local LocalPlayer = Players.LocalPlayer
    local gui = LocalPlayer:WaitForChild("PlayerGui"):FindFirstChild("EclipseUI") 
    
    if not gui then
        local screen = Instance.new("ScreenGui", LocalPlayer:WaitForChild("PlayerGui"))
        screen.Name = "NotifyGui"
        gui = screen
    end

    duration = duration or 3

    local notify = Instance.new("Frame", gui)
    notify.Size = UDim2.new(0, 260, 0, 70)
    notify.AnchorPoint = Vector2.new(1, 1)
    notify.Position = UDim2.new(1, 300, 1, -25)
    notify.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    notify.BorderSizePixel = 0
    notify.ZIndex = 1000

    Instance.new("UICorner", notify).CornerRadius = UDim.new(0, 8)
    
    local stroke = Instance.new("UIStroke", notify)
    stroke.Color = Color3.fromRGB(60, 60, 60)
    stroke.Thickness = 1

    local icon = Instance.new("ImageLabel", notify)
    icon.Size = UDim2.new(0, 42, 0, 42)
    icon.Position = UDim2.new(0, 12, 0.5, -21)
    icon.BackgroundTransparency = 1
    icon.Image = "rbxassetid://75089517810614"

    local titleLabel = Instance.new("TextLabel", notify)
    titleLabel.Size = UDim2.new(1, -65, 0, 22)
    titleLabel.Position = UDim2.new(0, 60, 0, 10)
    titleLabel.BackgroundTransparency = 1
    titleLabel.Font = Enum.Font.GothamBold
    titleLabel.Text = title
    titleLabel.TextSize = 15
    titleLabel.TextColor3 = Color3.fromRGB(255,255,255)
    titleLabel.TextXAlignment = Enum.TextXAlignment.Left

    local textLabel = Instance.new("TextLabel", notify)
    textLabel.Size = UDim2.new(1, -65, 0, 18)
    textLabel.Position = UDim2.new(0, 60, 0, 34)
    textLabel.BackgroundTransparency = 1
    textLabel.Font = Enum.Font.Gotham
    textLabel.Text = text
    textLabel.TextSize = 13
    textLabel.TextColor3 = Color3.fromRGB(180,180,180)
    textLabel.TextXAlignment = Enum.TextXAlignment.Left

    local barBg = Instance.new("Frame", notify)
    barBg.Size = UDim2.new(1, 0, 0, 3)
    barBg.Position = UDim2.new(0, 0, 1, -3)
    barBg.BackgroundColor3 = Color3.fromRGB(40,40,40)
    barBg.BorderSizePixel = 0

    local bar = Instance.new("Frame", barBg)
    bar.Size = UDim2.new(1, 0, 1, 0)
    bar.BackgroundColor3 = Color3.fromRGB(255,255,255)
    bar.BorderSizePixel = 0

    TweenService:Create(notify, TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {Position = UDim2.new(1, -20, 1, -25)}):Play()
    TweenService:Create(bar, TweenInfo.new(duration, Enum.EasingStyle.Linear), {Size = UDim2.new(0,0,1,0)}):Play()

    task.delay(duration, function()
        TweenService:Create(notify, TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.In), {Position = UDim2.new(1, 300, 1, -25)}):Play()
        task.wait(0.35)
        notify:Destroy()
    end)
end

task.spawn(function()
    task.wait(2)
    Notify("FTF Eclipse V3.5", "Welcome, " .. game.Players.LocalPlayer.Name .. ".", 4)
end)

local CROSSHAIR_SIZE = 26

local CrosshairLayer = Instance.new("Frame")
CrosshairLayer.Name = "CrosshairLayer"
CrosshairLayer.Size = UDim2.fromScale(1, 1)
CrosshairLayer.Position = UDim2.fromScale(0, 0)
CrosshairLayer.BackgroundTransparency = 1
CrosshairLayer.ClipsDescendants = true
CrosshairLayer.Active = false
CrosshairLayer.ZIndex = 100
CrosshairLayer.Parent = frame

local Crosshair = Instance.new("ImageLabel")
Crosshair.Name = "Crosshair_ID001"
Crosshair.Size = UDim2.fromOffset(
    CROSSHAIR_SIZE,
    CROSSHAIR_SIZE
)
Crosshair.AnchorPoint = Vector2.new(0.5, 0.5)
Crosshair.BackgroundTransparency = 1
Crosshair.Image = "rbxassetid://13210153721"
Crosshair.ScaleType = Enum.ScaleType.Fit
Crosshair.Visible = false
Crosshair.Active = false
Crosshair.ZIndex = 101
Crosshair.Parent = CrosshairLayer

local activeTouch = nil
local mouseHeld = false

local function UpdateCrosshair(position)
    local origin = frame.AbsolutePosition
    local size = frame.AbsoluteSize

    local x = position.X - origin.X
    local y = position.Y - origin.Y

    if x >= 0 and x <= size.X
    and y >= 0 and y <= size.Y then

        Crosshair.Position = UDim2.fromOffset(x, y)
        Crosshair.Visible = true
    else
        Crosshair.Visible = false
    end
end

UIS.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch then
        activeTouch = input
        UpdateCrosshair(input.Position)

    elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
        mouseHeld = true
        UpdateCrosshair(input.Position)
    end
end)

UIS.TouchMoved:Connect(function(input)
    if input == activeTouch then
        UpdateCrosshair(input.Position)
    end
end)

UIS.InputChanged:Connect(function(input)
    if mouseHeld
    and input.UserInputType == Enum.UserInputType.MouseMovement then
        UpdateCrosshair(input.Position)
    end
end)

UIS.InputEnded:Connect(function(input)
    if input == activeTouch then
        activeTouch = nil
    end

    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        mouseHeld = false
    end
end)

local bottomBar = Instance.new("Frame", frame)
bottomBar.Name = "BottomBar"
bottomBar.Size = UDim2.new(1, 0, 0, 16)
bottomBar.Position = UDim2.new(0, 0, 1, -16)
bottomBar.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
bottomBar.BackgroundTransparency = 1
bottomBar.BorderSizePixel = 0

local bottomStroke = Instance.new("UIStroke", bottomBar)
bottomStroke.Color = Color3.fromRGB(50, 50, 50)
bottomStroke.Thickness = 1
bottomStroke.Transparency = 0.5

local discordText = Instance.new("TextLabel", bottomBar)
discordText.Size = UDim2.new(0.5, 0, 1, 0)
discordText.Position = UDim2.new(0, 10, 0, 0)
discordText.BackgroundTransparency = 1
discordText.Text = "Discord:.gg/tDaAubSS3V"
discordText.Font = Enum.Font.GothamBold
discordText.TextSize = 10
discordText.TextColor3 = Color3.fromRGB(255, 255, 255)
discordText.TextXAlignment = Enum.TextXAlignment.Left

local versionText = Instance.new("TextLabel", bottomBar)
versionText.Size = UDim2.new(0.5, -10, 1, 0)
versionText.Position = UDim2.new(0.5, 0, 0, 0)
versionText.BackgroundTransparency = 1
versionText.Text = "FTF Eclipse V3.5 ".. deviceType.. " ┃ Thank you for using FTF Eclipse."
versionText.Font = Enum.Font.GothamBold
versionText.TextSize = 10
versionText.TextColor3 = Color3.fromRGB(255, 255, 255)
versionText.TextXAlignment = Enum.TextXAlignment.Right

local function CreateToggle(parent, text, default, callback)
    local key = "Toggle_" .. text:gsub("[^%w_]", "_")
    if getgenv().Eclipse_ToggleRegistry == nil then getgenv().Eclipse_ToggleRegistry = {} end

    local initial = default
    if getgenv()[key] ~= nil then
        initial = getgenv()[key]
    else
        getgenv()[key] = default
    end

    local toggleFrame = Instance.new("Frame", parent)
    toggleFrame.Size = UDim2.new(1, 0, 0, 22)
    toggleFrame.BackgroundTransparency = 1

    local label = Instance.new("TextLabel", toggleFrame)
    label.Size = UDim2.new(1, -50, 1, 0)
    label.BackgroundTransparency = 1
    label.Text = text
    label.Font = Enum.Font.GothamBold
    label.TextSize = 13
    label.TextColor3 = Color3.fromRGB(180, 180, 180)
    label.TextXAlignment = Enum.TextXAlignment.Left

    local toggle = Instance.new("TextButton", toggleFrame)
    toggle.Size = UDim2.new(0, 38, 0, 17)
    toggle.Position = UDim2.new(1, -40, 0.5, -9)
    toggle.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    toggle.BackgroundTransparency = initial and 0 or 1
    toggle.Text = ""
    toggle.AutoButtonColor = false
    Instance.new("UICorner", toggle).CornerRadius = UDim.new(1, 0)

    local stroke = Instance.new("UIStroke", toggle)
    stroke.Color = initial and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(100, 100, 100)
    stroke.Thickness = 1.5

    local circle = Instance.new("Frame", toggle)
    circle.Size = UDim2.new(0, 14, 0, 14)
    circle.Position = initial and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7)
    circle.BackgroundColor3 = initial and Color3.fromRGB(30, 30, 30) or Color3.fromRGB(220, 220, 220)
    circle.BorderSizePixel = 0
    Instance.new("UICorner", circle).CornerRadius = UDim.new(1, 0)

    local enabled = initial

    local function SetState(state, callCallback, skipLog)
        enabled = state
        getgenv()[key] = state

        TweenService:Create(circle, TweenInfo.new(0.15, Enum.EasingStyle.Quad), {
            Position = enabled and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7),
            BackgroundColor3 = enabled and Color3.fromRGB(30, 30, 30) or Color3.fromRGB(220, 220, 220)
        }):Play()

        TweenService:Create(toggle, TweenInfo.new(0.15, Enum.EasingStyle.Quad), {
            BackgroundTransparency = enabled and 0 or 1,
            BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        }):Play()

        TweenService:Create(stroke, TweenInfo.new(0.15), {
            Color = enabled and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(100, 100, 100)
        }):Play()

        if callCallback then
            if callback then
                pcall(callback, enabled)
            end
            if not skipLog and _G.ActionLog then
                pcall(_G.ActionLog, "Toggle", text, enabled)
            end
        end
    end

    getgenv().Eclipse_ToggleRegistry[key] = SetState
    getgenv()["Eclipse_Apply_" .. key] = function()
        SetState(getgenv()[key], true, false)
    end

    toggle.MouseButton1Click:Connect(function()
        SetState(not enabled, true, false)
        if DoSave then pcall(DoSave) end
    end)

    if initial == true then
        task.spawn(function()
            task.wait(0.5)
            SetState(true, true, true)
        end)
    end

    return toggleFrame
end

local tabs = {
	{Name = "Highlights", Icon = "rbxassetid://98889659045683"},
	{Name = "Visual", Icon = "rbxassetid://78134819718605"},
	{Name = "Progress", Icon = "rbxassetid://117215481109731"},
	{Name = "Textures", Icon = "rbxassetid://12623720992"},
	{Name = "Fog", Icon = "rbxassetid://88527860157418"},
	{Name = "Auto Farm", Icon = "rbxassetid://9768843948"},
	{Name = "HUD", Icon = "rbxassetid://11894535915"},
	{Name = "Advanced", Icon = "rbxassetid://101596398409097"},
	{Name = "Sounds", Icon = "rbxassetid://93160522453913"},
    {Name = "Visual Skins", Icon = "rbxassetid://138986094998542"},
    {Name = "Teleport", Icon = "rbxassetid://84854819063665"},    
    {Name = "Setting", Icon = "rbxassetid://11956055886"},
}

local pages = {}
local tabIndicators = {}
local tabShines = {}

for i, tab in ipairs(tabs) do
	local button = Instance.new("TextButton", sidebar)
	button.Size = UDim2.new(1, 0, 0, 22)
	button.BackgroundTransparency = 1
	button.Text = ""
	button.AutoButtonColor = false
	button.ClipsDescendants = true

	local indicator = Instance.new("Frame", button)
	indicator.Size = UDim2.new(0, 3, 0.7, 0)
	indicator.Position = UDim2.new(0, 0, 0.5, 0)
	indicator.AnchorPoint = Vector2.new(0, 0.5)
	indicator.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	indicator.BorderSizePixel = 0
	indicator.Visible = i == 1
	tabIndicators[tab.Name] = indicator

	local icon = Instance.new("ImageLabel", button)
	icon.Size = UDim2.new(0, 15, 0, 15)
	icon.Position = UDim2.new(0, 8, 0.5, 0)
	icon.AnchorPoint = Vector2.new(0, 0.5)
	icon.BackgroundTransparency = 1
	icon.Image = tab.Icon
	icon.ImageColor3 = i == 1 and Color3.fromRGB(220,220,220) or Color3.fromRGB(150,150,150)
	icon.ZIndex = 2

	local label = Instance.new("TextLabel", button)
	label.Name = "BaseLabel"
	label.Size = UDim2.new(1, -35, 1, 0)
	label.Position = UDim2.new(0, 32, 0, 0)
	label.BackgroundTransparency = 1
	label.Text = tab.Name
	label.Font = Enum.Font.GothamBold
	label.TextSize = 9
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextColor3 = i == 1 and Color3.fromRGB(220,220,220) or Color3.fromRGB(150,150,150)
	label.ZIndex = 1
	
	local shineLabel = Instance.new("TextLabel", button)
	shineLabel.Name = "ShineLabel"
	shineLabel.Size = UDim2.new(1, -35, 1, 0)
	shineLabel.Position = UDim2.new(0, 32, 0, 0)
	shineLabel.BackgroundTransparency = 1
	shineLabel.Text = tab.Name
	shineLabel.Font = Enum.Font.GothamBold
	shineLabel.TextSize = 9
	shineLabel.TextXAlignment = Enum.TextXAlignment.Left
	shineLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	shineLabel.ZIndex = 2
	shineLabel.Visible = true
	
	local shineGradient = Instance.new("UIGradient", shineLabel)
	shineGradient.Transparency = NumberSequence.new{
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, 1),
		NumberSequenceKeypoint.new(0.45, 0.2),
		NumberSequenceKeypoint.new(0.5, 0),
		NumberSequenceKeypoint.new(0.55, 0.2),
		NumberSequenceKeypoint.new(0.7, 1),
		NumberSequenceKeypoint.new(1, 1)
	}
	shineGradient.Offset = Vector2.new(-1.5, 0)
	
	tabShines[tab.Name] = {base = label, shine = shineLabel, gradient = shineGradient, icon = icon}

	local page = Instance.new("ScrollingFrame", content)
	page.Size = UDim2.new(1, 0, 1, 0)
	page.BackgroundTransparency = 1
	page.Visible = i == 1
	page.ScrollBarThickness = 4
	page.CanvasSize = UDim2.new(0, 0, 0, 0)
	page.AutomaticCanvasSize = Enum.AutomaticSize.Y
	page.ScrollingDirection = Enum.ScrollingDirection.Y
	page.ClipsDescendants = true
	Instance.new("UIListLayout", page).Padding = UDim.new(0, 10)
	Instance.new("UIPadding", page).PaddingTop = UDim.new(0, 10)
	Instance.new("UIPadding", page).PaddingLeft = UDim.new(0, 10)
	Instance.new("UIPadding", page).PaddingRight = UDim.new(0, 10)
	pages[tab.Name] = page

	button.MouseButton1Click:Connect(function()
		for _, p in pairs(pages) do p.Visible = false end
		page.Visible = true
		
		for name, ind in pairs(tabIndicators) do
			ind.Visible = false
			tabShines[name].base.TextColor3 = Color3.fromRGB(150,150,150)
			tabShines[name].icon.ImageColor3 = Color3.fromRGB(150,150,150)
		end
		indicator.Visible = true
		label.TextColor3 = Color3.fromRGB(220,220,220)
		icon.ImageColor3 = Color3.fromRGB(220,220,220)
	end)
	
	button.MouseEnter:Connect(function()
		if not indicator.Visible then
			TweenService:Create(label, TweenInfo.new(0.15), {TextColor3 = Color3.fromRGB(180,180,180)}):Play()
			TweenService:Create(icon, TweenInfo.new(0.15), {ImageColor3 = Color3.fromRGB(180,180,180)}):Play()
		end
	end)
	
	button.MouseLeave:Connect(function()
		if not indicator.Visible then
			TweenService:Create(label, TweenInfo.new(0.15), {TextColor3 = Color3.fromRGB(150,150,150)}):Play()
			TweenService:Create(icon, TweenInfo.new(0.15), {ImageColor3 = Color3.fromRGB(150,150,150)}):Play()
		end
	end)
end

local ShineTweenInfo = TweenInfo.new(
    2.5,
    Enum.EasingStyle.Linear,
    Enum.EasingDirection.InOut
)

task.spawn(function()
    while task.wait(2.5) do
        for _, data in pairs(tabShines) do
            if data.gradient and data.gradient.Parent then
                data.gradient.Offset = Vector2.new(-1.5, 0)

                TweenService:Create(
                    data.gradient,
                    ShineTweenInfo,
                    {
                        Offset = Vector2.new(1.5, 0)
                    }
                ):Play()
            end
        end
    end
end)

do
    local function getBeast()
        local players = game.Players:GetPlayers()
        for i = 1, #players do
            local player = players[i]
            local character = player.Character
            if character and character:FindFirstChild("Hammer") then
                return player
            end
        end
    end

    local HighlightMode = "Fill"
    local SAVE_FILE = "EclipseColors.json"

    local function ColorToTable(c)
        return {r = math.floor(c.R * 255 + 0.5), g = math.floor(c.G * 255 + 0.5), b = math.floor(c.B * 255 + 0.5)}
    end
    local function TableToColor(t, fallback)
        if type(t) == "table" and t.r and t.g and t.b then
            return Color3.fromRGB(t.r, t.g, t.b)
        end
        return fallback
    end

    local SavedColors = {}
    pcall(function()
        if isfile and isfile(SAVE_FILE) then
            SavedColors = HttpService:JSONDecode(readfile(SAVE_FILE))
        elseif getgenv and getgenv().EclipseSavedColors then
            SavedColors = getgenv().EclipseSavedColors
        end
    end)
    if type(SavedColors) ~= "table" then SavedColors = {} end
    if type(SavedColors.Transp) ~= "table" then SavedColors.Transp = {} end

    local function GetSaved(name, fallback) return TableToColor(SavedColors[name], fallback) end

    local DEFAULTS = {
        SurvivorFill = Color3.fromRGB(0, 255, 0),
        SurvivorOutline = Color3.fromRGB(127, 255, 127),
        BeastFill = Color3.fromRGB(255, 0, 0),
        BeastOutline = Color3.fromRGB(255, 127, 127),
        ComputerFill = Color3.fromRGB(13, 105, 172),
        ComputerOutline = Color3.fromRGB(20, 165, 255),
        FreezepodFill = Color3.fromRGB(120, 200, 255),
        FreezepodOutline = Color3.fromRGB(160, 255, 255),
        DoorFill = Color3.fromRGB(0, 255, 0),
        DoorFillClose = Color3.fromRGB(255, 0, 0),
        DoorOutline = Color3.fromRGB(0, 0, 0),
        CharmsSurvivor = Color3.fromRGB(0, 255, 0),
        CharmsBeast = Color3.fromRGB(255, 0, 0),
    }
    local DEFAULT_TRANSP = {
        BeastFill = 0.5, SurvivorFill = 0.5, ComputerFill = 0.5, FreezepodFill = 0.5, DoorFill = 0.5,
        BeastOutline = 0, SurvivorOutline = 0, ComputerOutline = 0, FreezepodOutline = 0, DoorOutline = 0,
        CharmsSurvivor = 0.3, CharmsBeast = 0.3,
    }
    local function GetSavedTransp(name)
        local v = SavedColors.Transp[name]
        if type(v) == "number" then return math.clamp(v, 0, 1) end
        return DEFAULT_TRANSP[name] or 0.5
    end
    local HighlightTransp = {}
    for k, v in pairs(DEFAULT_TRANSP) do HighlightTransp[k] = GetSavedTransp(k) end

    local ESPColors = {
        CharmsSurvivor = GetSaved("CharmsSurvivor", DEFAULTS.CharmsSurvivor),
        CharmsBeast = GetSaved("CharmsBeast", DEFAULTS.CharmsBeast),
        SquareSurvivor = Color3.fromRGB(0, 255, 0),
        SquareBeast = Color3.fromRGB(255, 0, 0),
        LineSurvivor = Color3.fromRGB(0, 255, 0),
        LineBeast = Color3.fromRGB(255, 0, 0),
    }

    local estilos = {
        Player = {
            Fill = {FillTransparency = HighlightTransp.SurvivorFill, OutlineTransparency = HighlightTransp.SurvivorOutline, FillColor = GetSaved("SurvivorFill", DEFAULTS.SurvivorFill), OutlineColor = GetSaved("SurvivorOutline", DEFAULTS.SurvivorOutline)},
            Outline = {FillTransparency = 1, OutlineTransparency = HighlightTransp.SurvivorOutline, FillColor = GetSaved("SurvivorFill", DEFAULTS.SurvivorFill), OutlineColor = GetSaved("SurvivorOutline", DEFAULTS.SurvivorOutline)}
        },
        Beast = {
            Fill = {FillTransparency = HighlightTransp.BeastFill, OutlineTransparency = HighlightTransp.BeastOutline, FillColor = GetSaved("BeastFill", DEFAULTS.BeastFill), OutlineColor = GetSaved("BeastOutline", DEFAULTS.BeastOutline)},
            Outline = {FillTransparency = 1, OutlineTransparency = HighlightTransp.BeastOutline, FillColor = GetSaved("BeastFill", DEFAULTS.BeastFill), OutlineColor = GetSaved("BeastOutline", DEFAULTS.BeastOutline)}
        },
        ComputerBlue = {
            Fill = {FillTransparency = HighlightTransp.ComputerFill, OutlineTransparency = HighlightTransp.ComputerOutline, FillColor = GetSaved("ComputerFill", DEFAULTS.ComputerFill), OutlineColor = GetSaved("ComputerOutline", DEFAULTS.ComputerOutline)},
            Outline = {FillTransparency = 1, OutlineTransparency = HighlightTransp.ComputerOutline, FillColor = GetSaved("ComputerFill", DEFAULTS.ComputerFill), OutlineColor = GetSaved("ComputerOutline", DEFAULTS.ComputerOutline)}
        },
        ComputerRed = {
            Fill = {FillTransparency = HighlightTransp.ComputerFill, OutlineTransparency = HighlightTransp.ComputerOutline, FillColor = GetSaved("ComputerFill", DEFAULTS.ComputerFill), OutlineColor = GetSaved("ComputerOutline", DEFAULTS.ComputerOutline)},
            Outline = {FillTransparency = 1, OutlineTransparency = HighlightTransp.ComputerOutline, FillColor = GetSaved("ComputerFill", DEFAULTS.ComputerFill), OutlineColor = GetSaved("ComputerOutline", DEFAULTS.ComputerOutline)}
        },
        ComputerGreen = {
            Fill = {FillTransparency = HighlightTransp.ComputerFill, OutlineTransparency = HighlightTransp.ComputerOutline, FillColor = GetSaved("ComputerFill", DEFAULTS.ComputerFill), OutlineColor = GetSaved("ComputerOutline", DEFAULTS.ComputerOutline)},
            Outline = {FillTransparency = 1, OutlineTransparency = HighlightTransp.ComputerOutline, FillColor = GetSaved("ComputerFill", DEFAULTS.ComputerFill), OutlineColor = GetSaved("ComputerOutline", DEFAULTS.ComputerOutline)}
        },
        Capsule = {
            Fill = {FillTransparency = HighlightTransp.FreezepodFill, OutlineTransparency = HighlightTransp.FreezepodOutline, FillColor = GetSaved("FreezepodFill", DEFAULTS.FreezepodFill), OutlineColor = GetSaved("FreezepodOutline", DEFAULTS.FreezepodOutline)},
            Outline = {FillTransparency = 1, OutlineTransparency = HighlightTransp.FreezepodOutline, FillColor = GetSaved("FreezepodFill", DEFAULTS.FreezepodFill), OutlineColor = GetSaved("FreezepodOutline", DEFAULTS.FreezepodOutline)}
        },
        Exit = {
            Fill = {FillTransparency = 0.5, OutlineTransparency = 0, FillColor = Color3.fromRGB(252, 255, 100), OutlineColor = Color3.fromRGB(255, 255, 160)},
            Outline = {FillTransparency = 1, OutlineTransparency = 0, FillColor = Color3.fromRGB(255, 255, 0), OutlineColor = Color3.fromRGB(255, 255, 0)}
        },
        DoorOpen = {
            Fill = {FillTransparency = HighlightTransp.DoorFill, OutlineTransparency = HighlightTransp.DoorOutline, FillColor = GetSaved("DoorFill", DEFAULTS.DoorFill), OutlineColor = GetSaved("DoorOutline", DEFAULTS.DoorOutline)},
            Outline = {FillTransparency = 1, OutlineTransparency = HighlightTransp.DoorOutline, FillColor = GetSaved("DoorFill", DEFAULTS.DoorFill), OutlineColor = GetSaved("DoorOutline", DEFAULTS.DoorOutline)}
        },
        DoorClose = {
            Fill = {FillTransparency = HighlightTransp.DoorFill, OutlineTransparency = HighlightTransp.DoorOutline, FillColor = GetSaved("DoorFill", DEFAULTS.DoorFillClose), OutlineColor = GetSaved("DoorOutline", DEFAULTS.DoorOutline)},
            Outline = {FillTransparency = 1, OutlineTransparency = HighlightTransp.DoorOutline, FillColor = GetSaved("DoorFill", DEFAULTS.DoorFillClose), OutlineColor = GetSaved("DoorOutline", DEFAULTS.DoorOutline)}
        }
    }

    local savePending = false
    local function SaveColors()
        if savePending then return end
        savePending = true
        task.delay(0.4, function()
            savePending = false
            local data = {
                SurvivorFill = ColorToTable(estilos.Player.Fill.FillColor),
                SurvivorOutline = ColorToTable(estilos.Player.Fill.OutlineColor),
                BeastFill = ColorToTable(estilos.Beast.Fill.FillColor),
                BeastOutline = ColorToTable(estilos.Beast.Fill.OutlineColor),
                ComputerFill = ColorToTable(estilos.ComputerBlue.Fill.FillColor),
                ComputerOutline = ColorToTable(estilos.ComputerBlue.Fill.OutlineColor),
                FreezepodFill = ColorToTable(estilos.Capsule.Fill.FillColor),
                FreezepodOutline = ColorToTable(estilos.Capsule.Fill.OutlineColor),
                DoorFill = ColorToTable(estilos.DoorOpen.Fill.FillColor),
                DoorOutline = ColorToTable(estilos.DoorOpen.Fill.OutlineColor),
                CharmsSurvivor = ColorToTable(ESPColors.CharmsSurvivor),
                CharmsBeast = ColorToTable(ESPColors.CharmsBeast),
                Transp = HighlightTransp,
            }
            SavedColors = data
            pcall(function()
                if getgenv then getgenv().EclipseSavedColors = data end
                if writefile then writefile(SAVE_FILE, HttpService:JSONEncode(data)) end
            end)
        end)
    end

    local function ApplyTransp(key, val)
        HighlightTransp[key] = val
        if key == "BeastFill" then estilos.Beast.Fill.FillTransparency = val
        elseif key == "SurvivorFill" then estilos.Player.Fill.FillTransparency = val
        elseif key == "ComputerFill" then estilos.ComputerBlue.Fill.FillTransparency = val estilos.ComputerRed.Fill.FillTransparency = val estilos.ComputerGreen.Fill.FillTransparency = val
        elseif key == "FreezepodFill" then estilos.Capsule.Fill.FillTransparency = val
        elseif key == "DoorFill" then estilos.DoorOpen.Fill.FillTransparency = val estilos.DoorClose.Fill.FillTransparency = val
        elseif key == "BeastOutline" then estilos.Beast.Fill.OutlineTransparency = val estilos.Beast.Outline.OutlineTransparency = val
        elseif key == "SurvivorOutline" then estilos.Player.Fill.OutlineTransparency = val estilos.Player.Outline.OutlineTransparency = val
        elseif key == "ComputerOutline" then estilos.ComputerBlue.Fill.OutlineTransparency = val estilos.ComputerBlue.Outline.OutlineTransparency = val estilos.ComputerRed.Fill.OutlineTransparency = val estilos.ComputerRed.Outline.OutlineTransparency = val estilos.ComputerGreen.Fill.OutlineTransparency = val estilos.ComputerGreen.Outline.OutlineTransparency = val
        elseif key == "FreezepodOutline" then estilos.Capsule.Fill.OutlineTransparency = val estilos.Capsule.Outline.OutlineTransparency = val
        elseif key == "DoorOutline" then estilos.DoorOpen.Fill.OutlineTransparency = val estilos.DoorOpen.Outline.OutlineTransparency = val estilos.DoorClose.Fill.OutlineTransparency = val estilos.DoorClose.Outline.OutlineTransparency = val
        elseif key == "CharmsSurvivor" or key == "CharmsBeast" then
            for _, d in ipairs(workspace:GetDescendants()) do
                if d:IsA("BoxHandleAdornment") then
                    local beastBox = (d.Color3 == ESPColors.CharmsBeast)
                    if (key == "CharmsBeast" and beastBox) or (key == "CharmsSurvivor" and not beastBox) then
                        d.Transparency = val
                    end
                end
            end
        end
    end

    local function aplicarHighlight(obj, tipo)
        if not obj then return end
        local highlight = obj:FindFirstChild("Highlight")
        if not highlight then
            highlight = Instance.new("Highlight", obj)
            highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        end
        local estilo = estilos[tipo][HighlightMode]
        highlight.FillTransparency = estilo.FillTransparency
        highlight.OutlineTransparency = estilo.OutlineTransparency
        highlight.FillColor = estilo.FillColor
        highlight.OutlineColor = estilo.OutlineColor
    end

    local settingsPageH = pages["Highlights"]
    local columnsH = Instance.new("Frame", settingsPageH)
    columnsH.Size = UDim2.new(1, 0, 0, 0)
    columnsH.AutomaticSize = Enum.AutomaticSize.Y
    columnsH.BackgroundTransparency = 1
    local columnsLayoutH = Instance.new("UIListLayout", columnsH)
    columnsLayoutH.FillDirection = Enum.FillDirection.Horizontal
    columnsLayoutH.Padding = UDim.new(0, 10)
    columnsLayoutH.SortOrder = Enum.SortOrder.LayoutOrder
    columnsLayoutH.HorizontalFlex = Enum.UIFlexAlignment.Fill
    columnsLayoutH.VerticalAlignment = Enum.VerticalAlignment.Top

    local leftColH = Instance.new("Frame", columnsH)
    leftColH.Size = UDim2.new(0.5, -5, 0, 0)
    leftColH.AutomaticSize = Enum.AutomaticSize.Y
    leftColH.BackgroundTransparency = 1
    leftColH.LayoutOrder = 1
    local leftLayoutH = Instance.new("UIListLayout", leftColH)
    leftLayoutH.FillDirection = Enum.FillDirection.Vertical
    leftLayoutH.Padding = UDim.new(0, 10)
    leftLayoutH.SortOrder = Enum.SortOrder.LayoutOrder

    local rightColH = Instance.new("Frame", columnsH)
    rightColH.Size = UDim2.new(0.5, -5, 0, 0)
    rightColH.AutomaticSize = Enum.AutomaticSize.Y
    rightColH.BackgroundTransparency = 1
    rightColH.LayoutOrder = 2
    local rightLayoutH = Instance.new("UIListLayout", rightColH)
    rightLayoutH.FillDirection = Enum.FillDirection.Vertical
    rightLayoutH.Padding = UDim.new(0, 10)
    rightLayoutH.SortOrder = Enum.SortOrder.LayoutOrder

    local box1H, content1H = CreateGroupbox(leftColH, "Objects Features")
    box1H.LayoutOrder = 1
    local computerHighlight = false
    local computerCache = {}
    CreateToggle(content1H, "Computer", false, function(state)
        computerHighlight = state
        if state and game.ReplicatedStorage:FindFirstChild("CurrentMap") and game.ReplicatedStorage.CurrentMap.Value then
            local map = game.ReplicatedStorage.CurrentMap.Value
            computerCache = {}
            for _, obj in ipairs(map:GetDescendants()) do
                if obj.Name == "ComputerTable" then table.insert(computerCache, obj) end
            end
            task.spawn(function()
                while computerHighlight do
                    task.wait(1)
                    for _, computer in ipairs(computerCache) do
                        if computer and computer:FindFirstChild("Screen") then
                            local c = computer.Screen.Color
                            if c.R >= c.G and c.R >= c.B then aplicarHighlight(computer, "ComputerRed")
                            elseif c.G >= c.R and c.G >= c.B then aplicarHighlight(computer, "ComputerGreen")
                            else aplicarHighlight(computer, "ComputerBlue") end
                        end
                    end
                end
                for _, computer in ipairs(computerCache) do
                    if computer and computer:FindFirstChild("Highlight") then computer.Highlight:Destroy() end
                end
            end)
        else
            for _, computer in ipairs(computerCache) do
                if computer and computer:FindFirstChild("Highlight") then computer.Highlight:Destroy() end
            end
            computerCache = {}
        end
    end)
    local capsuleHighlight = false
    local capsuleCache = {}
    CreateToggle(content1H, "Capsule", false, function(state)
        capsuleHighlight = state
        if state then
            capsuleCache = {}
            for _, obj in ipairs(workspace:GetDescendants()) do
                if obj.Name == "FreezePod" then table.insert(capsuleCache, obj) end
            end
            task.spawn(function()
                while capsuleHighlight do
                    task.wait(1)
                    for _, capsule in ipairs(capsuleCache) do
                        if capsule then aplicarHighlight(capsule, "Capsule") end
                    end
                end
                for _, capsule in ipairs(capsuleCache) do
                    if capsule and capsule:FindFirstChild("Highlight") then capsule.Highlight:Destroy() end
                end
                capsuleCache = {}
            end)
        else
            for _, capsule in ipairs(capsuleCache) do
                if capsule and capsule:FindFirstChild("Highlight") then capsule.Highlight:Destroy() end
            end
            capsuleCache = {}
        end
    end)
    local exitHighlight = false
    local exitCache = {}
    CreateToggle(content1H, "Exit", false, function(state)
        exitHighlight = state
        if state then
            exitCache = {}
            for _, obj in ipairs(workspace:GetDescendants()) do
                if obj.Name == "ExitDoor" then table.insert(exitCache, obj) end
            end
            task.spawn(function()
                while exitHighlight do
                    task.wait(1)
                    for _, exit in ipairs(exitCache) do
                        if exit then aplicarHighlight(exit, "Exit") end
                    end
                end
                for _, exit in ipairs(exitCache) do
                    if exit and exit:FindFirstChild("Highlight") then exit.Highlight:Destroy() end
                end
                exitCache = {}
            end)
        else
            for _, exit in ipairs(exitCache) do
                if exit and exit:FindFirstChild("Highlight") then exit.Highlight:Destroy() end
            end
            exitCache = {}
        end
    end)
    local doorHighlight = false
    local doorCache = {}
    CreateToggle(content1H, "Door", false, function(state)
        doorHighlight = state
        if state then
            doorCache = {}
            for _, door in ipairs(workspace:GetDescendants()) do
                if door.Name == "SingleDoor" or door.Name == "DoubleDoor" then table.insert(doorCache, door) end
            end
            task.spawn(function()
                while doorHighlight do
                    task.wait(0.5)
                    for _, door in ipairs(doorCache) do
                        if door and door.Parent and door:FindFirstChild("DoorTrigger") then
                            local action = door.DoorTrigger:FindFirstChild("ActionSign")
                            if action then
                                if action.Value == 11 then aplicarHighlight(door, "DoorOpen")
                                elseif action.Value == 10 then aplicarHighlight(door, "DoorClose") end
                            end
                        end
                    end
                end
                for _, door in ipairs(doorCache) do
                    local hl = door and door:FindFirstChildOfClass("Highlight")
                    if hl then hl:Destroy() end
                end
                doorCache = {}
            end)
        else
            for _, door in ipairs(doorCache) do
                local hl = door and door:FindFirstChildOfClass("Highlight")
                if hl then hl:Destroy() end
            end
            doorCache = {}
        end
    end)

    local box3H, content3H = CreateGroupbox(leftColH, "Settings Highlights")
    box3H.LayoutOrder = 2
    local chipHolder = Instance.new("Frame", content3H)
    chipHolder.Size = UDim2.new(1, 0, 0, 40)
    chipHolder.BackgroundTransparency = 1
    local layout = Instance.new("UIListLayout", chipHolder)
    layout.FillDirection = Enum.FillDirection.Horizontal
    layout.HorizontalAlignment = Enum.HorizontalAlignment.Left
    layout.VerticalAlignment = Enum.VerticalAlignment.Center
    layout.Padding = UDim.new(0, 8)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    local chips = {}
    local function CreateChip(text)
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(0, 80, 0, 28)
        btn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
        btn.Text = ""
        btn.AutoButtonColor = false
        btn.Parent = chipHolder
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
        local stroke = Instance.new("UIStroke", btn)
        stroke.Color = Color3.fromRGB(90, 90, 90)
        stroke.Thickness = 1.2
        local label = Instance.new("TextLabel", btn)
        label.Size = UDim2.new(1, 0, 1, 0)
        label.BackgroundTransparency = 1
        label.Text = text
        label.TextColor3 = Color3.fromRGB(255, 255, 255)
        label.Font = Enum.Font.GothamBold
        label.TextSize = 13
        local function setSelected(state)
            if state then
                TweenService:Create(btn, TweenInfo.new(0.15), {BackgroundColor3 = Color3.fromRGB(255, 255, 255)}):Play()
                TweenService:Create(stroke, TweenInfo.new(0.15), {Color = Color3.fromRGB(255, 255, 255), Thickness = 2}):Play()
                label.TextColor3 = Color3.fromRGB(0, 0, 0)
            else
                TweenService:Create(btn, TweenInfo.new(0.15), {BackgroundColor3 = Color3.fromRGB(40, 40, 40)}):Play()
                TweenService:Create(stroke, TweenInfo.new(0.15), {Color = Color3.fromRGB(90, 90, 90), Thickness = 1.2}):Play()
                label.TextColor3 = Color3.fromRGB(255, 255, 255)
            end
        end
        btn.MouseButton1Click:Connect(function()
            HighlightMode = text
            for _, chip in pairs(chips) do chip.setSelected(chip.name == HighlightMode) end
        end)
        chips[text] = {name = text, setSelected = setSelected}
        setSelected(text == HighlightMode)
    end
    CreateChip("Fill")
    CreateChip("Outline")

    local pickerSetters = {}
    local transpSetters = {}

    local function CreateResetButton(parent, text, order, onClick)
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, 0, 0, 22)
        btn.LayoutOrder = order
        btn.BackgroundTransparency = 1
        btn.Text = text
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 13
        btn.TextColor3 = Color3.fromRGB(180, 180, 180)
        btn.TextXAlignment = Enum.TextXAlignment.Left
        btn.AutoButtonColor = false
        btn.Parent = parent
        btn.MouseEnter:Connect(function() btn.TextColor3 = Color3.fromRGB(255, 255, 255) end)
        btn.MouseLeave:Connect(function() btn.TextColor3 = Color3.fromRGB(180, 180, 180) end)
        btn.MouseButton1Click:Connect(onClick)
        return btn
    end

    local function CreateColorPicker(parent, name, defaultColor, onChange, order, transpKey)
        local parentLayout = parent:FindFirstChildOfClass("UIListLayout")
        if parentLayout then parentLayout.SortOrder = Enum.SortOrder.LayoutOrder end
        local h, s, v = defaultColor:ToHSV()
        local transpVal = transpKey and HighlightTransp[transpKey] or 0.5

        local holder = Instance.new("Frame")
        holder.Name = name .. "_Holder"
        holder.BackgroundTransparency = 1
        holder.Size = UDim2.new(1, 0, 0, 0)
        holder.AutomaticSize = Enum.AutomaticSize.Y
        holder.ClipsDescendants = false
        holder.LayoutOrder = order or 0
        holder.Active = true
        holder.Parent = parent
        local holderLayout = Instance.new("UIListLayout", holder)
        holderLayout.FillDirection = Enum.FillDirection.Vertical
        holderLayout.Padding = UDim.new(0, 6)
        holderLayout.SortOrder = Enum.SortOrder.LayoutOrder
        local row = Instance.new("Frame")
        row.Name = name
        row.BackgroundTransparency = 1
        row.Size = UDim2.new(1, 0, 0, 28)
        row.LayoutOrder = 1
        row.Parent = holder
        local label = Instance.new("TextLabel")
        label.BackgroundTransparency = 1
        label.Size = UDim2.new(1, -40, 1, 0)
        label.Font = Enum.Font.GothamBold
        label.TextSize = 13
        label.TextColor3 = Color3.fromRGB(180, 180, 180)
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.Text = name
        label.Parent = row
        local preview = Instance.new("TextButton")
        preview.BackgroundColor3 = defaultColor
        preview.Size = UDim2.new(0, 26, 0, 22)
        preview.Position = UDim2.new(1, -26, 0, 3)
        preview.Text = ""
        preview.AutoButtonColor = false
        preview.Active = true
        preview.ZIndex = 5
        preview.Parent = row
        Instance.new("UICorner", preview).CornerRadius = UDim.new(0, 4)
        Instance.new("UIStroke", preview).Color = Color3.fromRGB(70, 70, 70)

        local picker = Instance.new("Frame")
        picker.Name = "Picker"
        picker.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
        picker.Size = UDim2.new(1, 0, 0, 148)
        picker.Visible = false
        picker.LayoutOrder = 2
        picker.ZIndex = 5
        picker.Active = true
        picker.Parent = holder
        Instance.new("UICorner", picker).CornerRadius = UDim.new(0, 8)
        Instance.new("UIStroke", picker).Color = Color3.fromRGB(70, 70, 70)

        local svBox = Instance.new("ImageButton")
        svBox.Name = "SVBox"
        svBox.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
        svBox.Position = UDim2.new(0, 10, 0, 10)
        svBox.Size = UDim2.new(1, -42, 1, -58)
        svBox.AutoButtonColor = false
        svBox.Active = true
        svBox.ZIndex = 6
        svBox.Image = ""
        svBox.Parent = picker
        Instance.new("UICorner", svBox).CornerRadius = UDim.new(0, 6)
        local whiteOverlay = Instance.new("Frame")
        whiteOverlay.Name = "WhiteGradient"
        whiteOverlay.BackgroundColor3 = Color3.new(1, 1, 1)
        whiteOverlay.BorderSizePixel = 0
        whiteOverlay.Size = UDim2.new(1, 0, 1, 0)
        whiteOverlay.ZIndex = 7
        whiteOverlay.Active = false
        whiteOverlay.Parent = svBox
        Instance.new("UICorner", whiteOverlay).CornerRadius = UDim.new(0, 6)
        local satGrad = Instance.new("UIGradient")
        satGrad.Rotation = 0
        satGrad.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(1, 1, 1))
        satGrad.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1)})
        satGrad.Parent = whiteOverlay
        local valFrame = Instance.new("Frame")
        valFrame.Name = "BlackGradient"
        valFrame.BackgroundColor3 = Color3.new(0, 0, 0)
        valFrame.BorderSizePixel = 0
        valFrame.Size = UDim2.new(1, 0, 1, 0)
        valFrame.ZIndex = 8
        valFrame.Active = false
        valFrame.Parent = svBox
        Instance.new("UICorner", valFrame).CornerRadius = UDim.new(0, 6)
        local valGrad = Instance.new("UIGradient")
        valGrad.Rotation = 90
        valGrad.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0)})
        valGrad.Parent = valFrame
        local svCursor = Instance.new("Frame")
        svCursor.Name = "SVCursor"
        svCursor.Size = UDim2.new(0, 14, 0, 14)
        svCursor.BackgroundTransparency = 1
        svCursor.ZIndex = 10
        svCursor.Active = false
        svCursor.Parent = svBox
        local svInner = Instance.new("Frame")
        svInner.Size = UDim2.new(1, -4, 1, -4)
        svInner.Position = UDim2.new(0, 2, 0, 2)
        svInner.BackgroundTransparency = 1
        svInner.ZIndex = 10
        svInner.Active = false
        svInner.Parent = svCursor
        Instance.new("UICorner", svInner).CornerRadius = UDim.new(1, 0)
        local svStroke = Instance.new("UIStroke", svInner)
        svStroke.Color = Color3.fromRGB(255, 255, 255)
        svStroke.Thickness = 2
        local hueBar = Instance.new("ImageButton")
        hueBar.Name = "HueBar"
        hueBar.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        hueBar.Position = UDim2.new(1, -22, 0, 10)
        hueBar.Size = UDim2.new(0, 12, 1, -58)
        hueBar.AutoButtonColor = false
        hueBar.Active = true
        hueBar.ZIndex = 6
        hueBar.Image = ""
        hueBar.Parent = picker
        Instance.new("UICorner", hueBar).CornerRadius = UDim.new(1, 0)
        local hueGrad = Instance.new("UIGradient")
        hueGrad.Rotation = 90
        hueGrad.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromHSV(0, 1, 1)),
            ColorSequenceKeypoint.new(0.16, Color3.fromHSV(0.16, 1, 1)),
            ColorSequenceKeypoint.new(0.33, Color3.fromHSV(0.33, 1, 1)),
            ColorSequenceKeypoint.new(0.5, Color3.fromHSV(0.5, 1, 1)),
            ColorSequenceKeypoint.new(0.66, Color3.fromHSV(0.66, 1, 1)),
            ColorSequenceKeypoint.new(0.83, Color3.fromHSV(0.83, 1, 1)),
            ColorSequenceKeypoint.new(1, Color3.fromHSV(1, 1, 1))
        })
        hueGrad.Parent = hueBar
        local hueCursor = Instance.new("Frame")
        hueCursor.Name = "HueCursor"
        hueCursor.Size = UDim2.new(1, 6, 0, 6)
        hueCursor.Position = UDim2.new(0, -3, 0, 0)
        hueCursor.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        hueCursor.BorderSizePixel = 0
        hueCursor.ZIndex = 10
        hueCursor.Active = false
        hueCursor.Parent = hueBar
        Instance.new("UICorner", hueCursor).CornerRadius = UDim.new(1, 0)
        Instance.new("UIStroke", hueCursor).Color = Color3.fromRGB(0, 0, 0)

        local transpLabel = Instance.new("TextLabel")
        transpLabel.Name = "TransparencyLabel"
        transpLabel.BackgroundTransparency = 1
        transpLabel.Position = UDim2.new(0, 10, 0, 118)
        transpLabel.Size = UDim2.new(1, -60, 0, 14)
        transpLabel.Font = Enum.Font.Gotham
        transpLabel.TextSize = 12
        transpLabel.TextColor3 = Color3.fromRGB(180, 180, 180)
        transpLabel.TextXAlignment = Enum.TextXAlignment.Left
        transpLabel.Text = "Transparency"
        transpLabel.Parent = picker
        local transpValLabel = Instance.new("TextLabel")
        transpValLabel.Name = "TransparencyValue"
        transpValLabel.BackgroundTransparency = 1
        transpValLabel.Position = UDim2.new(1, -50, 0, 118)
        transpValLabel.Size = UDim2.new(0, 40, 0, 14)
        transpValLabel.Font = Enum.Font.Gotham
        transpValLabel.TextSize = 12
        transpValLabel.TextColor3 = Color3.fromRGB(180, 180, 180)
        transpValLabel.TextXAlignment = Enum.TextXAlignment.Right
        transpValLabel.Text = string.format("%.2f", transpVal)
        transpValLabel.Parent = picker
        local transpTrack = Instance.new("TextButton")
        transpTrack.Name = "TranspTrack"
        transpTrack.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
        transpTrack.Position = UDim2.new(0, 10, 0, 134)
        transpTrack.Size = UDim2.new(1, -20, 0, 6)
        transpTrack.Text = ""
        transpTrack.AutoButtonColor = false
        transpTrack.Active = true
        transpTrack.ZIndex = 6
        transpTrack.Parent = picker
        Instance.new("UICorner", transpTrack).CornerRadius = UDim.new(1, 0)
        local transpFill = Instance.new("Frame")
        transpFill.Name = "TranspFill"
        transpFill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        transpFill.BorderSizePixel = 0
        transpFill.Size = UDim2.new(transpVal, 0, 1, 0)
        transpFill.ZIndex = 7
        transpFill.Parent = transpTrack
        Instance.new("UICorner", transpFill).CornerRadius = UDim.new(1, 0)

        local function setTransp(val, fire)
            val = math.clamp(val, 0, 1)
            transpVal = val
            transpFill.Size = UDim2.new(val, 0, 1, 0)
            transpValLabel.Text = string.format("%.2f", val)
            if transpKey then
                HighlightTransp[transpKey] = val
                if fire ~= false then ApplyTransp(transpKey, val) end
            end
            if fire ~= false then SaveColors() end
        end
        if transpKey then transpSetters[transpKey] = function(v) setTransp(v, false) ApplyTransp(transpKey, v) end end

        local draggingTransp = false
        local dragInputTransp = nil
        local function updateTransp(input)
            local pos = transpTrack.AbsolutePosition
            local size = transpTrack.AbsoluteSize
            if size.X <= 0 then return end
            setTransp(math.clamp((input.Position.X - pos.X) / size.X, 0, 1))
        end
        transpTrack.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                draggingTransp = true
                dragInputTransp = input
                updateTransp(input)
            end
        end)
        transpTrack.InputEnded:Connect(function(input)
            if input == dragInputTransp then
                draggingTransp = false
                dragInputTransp = nil
            end
        end)

        local function updateVisual()
            h = h % 1
            s = math.clamp(s, 0, 1)
            v = math.clamp(v, 0, 1)
            local color = Color3.fromHSV(h, s, v)
            preview.BackgroundColor3 = color
            svBox.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
            svCursor.Position = UDim2.new(s, -7, 1 - v, -7)
            hueCursor.Position = UDim2.new(0, -3, h, -3)
            if onChange then onChange(color) end
            SaveColors()
        end
        local function setColor(newColor)
            h, s, v = newColor:ToHSV()
            updateVisual()
        end
        pickerSetters[name] = setColor
        local draggingSV = false
        local draggingHue = false
        local dragInput = nil
        local function updateSV(input)
            local pos = svBox.AbsolutePosition
            local size = svBox.AbsoluteSize
            if size.X <= 0 or size.Y <= 0 then return end
            s = math.clamp((input.Position.X - pos.X) / size.X, 0, 1)
            v = 1 - math.clamp((input.Position.Y - pos.Y) / size.Y, 0, 1)
            updateVisual()
        end
        local function updateHue(input)
            local pos = hueBar.AbsolutePosition
            local size = hueBar.AbsoluteSize
            if size.Y <= 0 then return end
            h = math.clamp((input.Position.Y - pos.Y) / size.Y, 0, 1)
            updateVisual()
        end
        svBox.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then draggingSV = true dragInput = input updateSV(input) end
        end)
        hueBar.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then draggingHue = true dragInput = input updateHue(input) end
        end)
        UIS.InputChanged:Connect(function(input)
            if draggingTransp and input == dragInputTransp then
                if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then updateTransp(input) end
                return
            end
            if not draggingSV and not draggingHue then return end
            if input.UserInputType == Enum.UserInputType.MouseMovement then
                if draggingSV then updateSV(input) elseif draggingHue then updateHue(input) end
            elseif input.UserInputType == Enum.UserInputType.Touch and input == dragInput then
                if draggingSV then updateSV(input) elseif draggingHue then updateHue(input) end
            end
        end)
        UIS.InputEnded:Connect(function(input)
            if input == dragInputTransp then
                draggingTransp = false
                dragInputTransp = nil
            end
            if input.UserInputType == Enum.UserInputType.MouseButton1 or (input.UserInputType == Enum.UserInputType.Touch and input == dragInput) then
                draggingSV = false
                draggingHue = false
                dragInput = nil
            end
        end)
        preview.MouseButton1Click:Connect(function()
            picker.Visible = not picker.Visible
            task.wait()
            holder.Size = UDim2.new(1, 0, 0, 0)
        end)
        updateVisual()
        return setColor
    end

    local boxOutlineH, contentOutlineH = CreateGroupbox(leftColH, "Outline Customization")
    boxOutlineH.LayoutOrder = 3
    CreateColorPicker(contentOutlineH, "Beast Outline", estilos.Beast.Fill.OutlineColor, function(c)
        estilos.Beast.Fill.OutlineColor = c
        estilos.Beast.Outline.OutlineColor = c
    end, 1, "BeastOutline")
    CreateColorPicker(contentOutlineH, "Survivor Outline", estilos.Player.Fill.OutlineColor, function(c)
        estilos.Player.Fill.OutlineColor = c
        estilos.Player.Outline.OutlineColor = c
    end, 2, "SurvivorOutline")
    CreateColorPicker(contentOutlineH, "Computer Outline", estilos.ComputerBlue.Fill.OutlineColor, function(c)
        estilos.ComputerBlue.Fill.OutlineColor = c
        estilos.ComputerRed.Fill.OutlineColor = c
        estilos.ComputerGreen.Fill.OutlineColor = c
        estilos.ComputerBlue.Outline.OutlineColor = c
        estilos.ComputerRed.Outline.OutlineColor = c
        estilos.ComputerGreen.Outline.OutlineColor = c
    end, 3, "ComputerOutline")
    CreateColorPicker(contentOutlineH, "Freezepod Outline", estilos.Capsule.Fill.OutlineColor, function(c)
        estilos.Capsule.Fill.OutlineColor = c
        estilos.Capsule.Outline.OutlineColor = c
    end, 4, "FreezepodOutline")
    CreateColorPicker(contentOutlineH, "Door Outline", estilos.DoorOpen.Fill.OutlineColor, function(c)
        estilos.DoorOpen.Fill.OutlineColor = c
        estilos.DoorOpen.Outline.OutlineColor = c
        estilos.DoorClose.Fill.OutlineColor = c
        estilos.DoorClose.Outline.OutlineColor = c
    end, 5, "DoorOutline")
    CreateResetButton(contentOutlineH, "Reset All Outline", 99, function()
        if pickerSetters["Beast Outline"] then pickerSetters["Beast Outline"](DEFAULTS.BeastOutline) end
        if pickerSetters["Survivor Outline"] then pickerSetters["Survivor Outline"](DEFAULTS.SurvivorOutline) end
        if pickerSetters["Computer Outline"] then pickerSetters["Computer Outline"](DEFAULTS.ComputerOutline) end
        if pickerSetters["Freezepod Outline"] then pickerSetters["Freezepod Outline"](DEFAULTS.FreezepodOutline) end
        if pickerSetters["Door Outline"] then pickerSetters["Door Outline"](DEFAULTS.DoorOutline) end
        if transpSetters["BeastOutline"] then transpSetters["BeastOutline"](DEFAULT_TRANSP.BeastOutline) end
        if transpSetters["SurvivorOutline"] then transpSetters["SurvivorOutline"](DEFAULT_TRANSP.SurvivorOutline) end
        if transpSetters["ComputerOutline"] then transpSetters["ComputerOutline"](DEFAULT_TRANSP.ComputerOutline) end
        if transpSetters["FreezepodOutline"] then transpSetters["FreezepodOutline"](DEFAULT_TRANSP.FreezepodOutline) end
        if transpSetters["DoorOutline"] then transpSetters["DoorOutline"](DEFAULT_TRANSP.DoorOutline) end
        SaveColors()
    end)

    local espGroup, espContent = CreateGroupbox(rightColH, "ESPs Features")
    espGroup.LayoutOrder = 1
    local playerHighlight = false
    local playerHighlightCache = {}
    local playerHighlightConnections = {}
    local playerNameCache = {}
    CreateToggle(espContent, "Highlights", false, function(state)
        playerHighlight = state
        if state then
            playerHighlightCache = {}
            playerHighlightConnections = {}
            local function addPlayerESP(plr)
                if plr == game.Players.LocalPlayer then return end
                table.insert(playerHighlightCache, plr)
            end
            local function removePlayerESP(plr)
                for i, v in ipairs(playerHighlightCache) do if v == plr then table.remove(playerHighlightCache, i) break end end
                if plr.Character then
                    if plr.Character:FindFirstChild("Highlight") then plr.Character.Highlight:Destroy() end
                    local bb = playerNameCache[plr.Character]
                    if bb then pcall(function() bb:Destroy() end) playerNameCache[plr.Character] = nil end
                end
            end
            local function applyNameESP(plr, character, color)
                if not character then return end
                local head = character:FindFirstChild("Head")
                if not head then return end
                local existing = playerNameCache[character]
                if existing then pcall(function() existing.TextLabel.TextColor3 = color existing.TextLabel.Text = plr.Name end) return end
                local billboard = Instance.new("BillboardGui")
                billboard.Name = "NameESP"
                billboard.Adornee = head
                billboard.AlwaysOnTop = true
                billboard.Size = UDim2.new(0, 100, 0, 25)
                billboard.StudsOffset = Vector3.new(0, 2.5, 0)
                local text = Instance.new("TextLabel")
                text.Size = UDim2.new(1, 0, 1, 0)
                text.BackgroundTransparency = 1
                text.TextSize = 12
                text.Font = Enum.Font.SourceSansBold
                text.Text = plr.Name
                text.TextColor3 = color
                text.Parent = billboard
                billboard.Parent = head
                playerNameCache[character] = billboard
            end
            for _, plr in ipairs(game.Players:GetPlayers()) do addPlayerESP(plr) end
            table.insert(playerHighlightConnections, game.Players.PlayerAdded:Connect(function(plr) if playerHighlight then addPlayerESP(plr) end end))
            table.insert(playerHighlightConnections, game.Players.PlayerRemoving:Connect(removePlayerESP))
            task.spawn(function()
                while playerHighlight do
                    task.wait(1)
                    for _, plr in ipairs(playerHighlightCache) do
                        if plr.Character then
                            local tipo = (getBeast and plr == getBeast()) and "Beast" or "Player"
                            aplicarHighlight(plr.Character, tipo)
                            local hl = plr.Character:FindFirstChildOfClass("Highlight")
                            if hl then applyNameESP(plr, plr.Character, hl.FillColor) end
                        end
                    end
                end
                for _, plr in ipairs(playerHighlightCache) do removePlayerESP(plr) end
                for _, c in ipairs(playerHighlightConnections) do c:Disconnect() end
                playerHighlightCache, playerHighlightConnections, playerNameCache = {}, {}, {}
            end)
        else
            for _, c in ipairs(playerHighlightConnections) do c:Disconnect() end
            for _, plr in ipairs(playerHighlightCache) do
                if plr.Character then
                    if plr.Character:FindFirstChild("Highlight") then plr.Character.Highlight:Destroy() end
                    local bb = playerNameCache[plr.Character]
                    if bb then pcall(function() bb:Destroy() end) end
                end
            end
            playerHighlightCache, playerHighlightConnections, playerNameCache = {}, {}, {}
        end
    end)

    local playerBox = false
    local playerBoxCache = {}
    local playerBoxConnections = {}
    CreateToggle(espContent, "Charms", false, function(state)
        playerBox = state
        local LocalPlayer = Players.LocalPlayer
        local function isBoxPart(part)
            if not part:IsA("BasePart") then return false end
            if part.Name == "HumanoidRootPart" then return false end
            if part:FindFirstAncestorOfClass("Accessory") then return false end
            local model = part:FindFirstAncestorOfClass("Model")
            if not model then return false end
            local humanoid = model:FindFirstChildOfClass("Humanoid")
            if not humanoid or humanoid.RigType ~= Enum.HumanoidRigType.R6 then return false end
            return part.Name == "Head" or part.Name == "Torso" or part.Name == "Left Arm" or part.Name == "Right Arm" or part.Name == "Left Leg" or part.Name == "Right Leg"
        end
        local function clearESP(character)
            local list = playerBoxCache[character]
            if list then for _, obj in ipairs(list) do pcall(function() obj:Destroy() end) end playerBoxCache[character] = nil end
        end
        local function applyBoxESP(plr, character, color)
            if not character then return end
            local isBeast = getBeast and plr == getBeast()
            local transp = isBeast and HighlightTransp.CharmsBeast or HighlightTransp.CharmsSurvivor
            local cached = playerBoxCache[character]
            if cached then for _, obj in ipairs(cached) do pcall(function() if obj:IsA("BoxHandleAdornment") then obj.Color3 = color obj.Transparency = transp end end) end return end
            playerBoxCache[character] = {}
            local list = playerBoxCache[character]
            for _, part in ipairs(character:GetDescendants()) do
                if isBoxPart(part) then
                    pcall(function()
                        local box = Instance.new("BoxHandleAdornment")
                        box.Adornee = part box.AlwaysOnTop = true box.ZIndex = 10 box.Size = part.Size box.Transparency = transp box.Color3 = color box.Parent = part
                        table.insert(list, box)
                    end)
                end
            end
        end
        if state then
            local playerList = Players:GetPlayers()
            playerBoxConnections.loop = task.spawn(function()
                while playerBox do
                    task.wait(1)
                    for _, plr in ipairs(playerList) do
                        if plr ~= LocalPlayer and plr.Character then
                            local color = (getBeast and plr == getBeast()) and ESPColors.CharmsBeast or ESPColors.CharmsSurvivor
                            pcall(function() applyBoxESP(plr, plr.Character, color) end)
                        end
                    end
                end
            end)
            playerBoxConnections.added = Players.PlayerAdded:Connect(function(plr) table.insert(playerList, plr) end)
            playerBoxConnections.removing = Players.PlayerRemoving:Connect(function(plr)
                if plr.Character then pcall(function() clearESP(plr.Character) end) end
                for i, v in ipairs(playerList) do if v == plr then table.remove(playerList, i) break end end
            end)
        else
            for char, list in pairs(playerBoxCache) do for _, obj in ipairs(list) do pcall(function() obj:Destroy() end) end playerBoxCache[char] = nil end
            if playerBoxConnections.loop then task.cancel(playerBoxConnections.loop) playerBoxConnections.loop = nil end
            if playerBoxConnections.added then playerBoxConnections.added:Disconnect() playerBoxConnections.added = nil end
            if playerBoxConnections.removing then playerBoxConnections.removing:Disconnect() playerBoxConnections.removing = nil end
        end
    end)

    local playerSquare = false
    local playerSquareCache = {}
    local playerSquareConnections = {}
    CreateToggle(espContent, "Square", false, function(state)
        playerSquare = state
        local lplr = Players.LocalPlayer
        local camera = workspace.CurrentCamera
        local function clearSquare(plr)
            if playerSquareCache[plr] then
                pcall(function() playerSquareCache[plr]:Remove() end)
                playerSquareCache[plr] = nil
            end
        end
        local function createSquare(plr)
            if plr == lplr then return end
            if playerSquareCache[plr] then pcall(function() playerSquareCache[plr]:Remove() end) end
            local sq = Drawing.new("Square") sq.Visible = false sq.Color = Color3.new(0, 255, 0) sq.Thickness = 1 sq.Transparency = 1 sq.Filled = false
            playerSquareCache[plr] = sq
        end
        if state then
            for _, plr in ipairs(Players:GetPlayers()) do createSquare(plr) end
            playerSquareConnections.added = Players.PlayerAdded:Connect(createSquare)
            playerSquareConnections.removing = Players.PlayerRemoving:Connect(function(plr) clearSquare(plr) end)
            local acc = 0
            playerSquareConnections.loop = RunService.RenderStepped:Connect(function(dt)
                acc += dt
                if acc < 0.05 then return end
                acc = 0
                local beast = getBeast()
                for _, plr in ipairs(Players:GetPlayers()) do
                    local sq = playerSquareCache[plr]
                    if sq and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") and plr.Character:FindFirstChild("Humanoid") and plr.Character.Humanoid.Health > 0 then
                        local rp = plr.Character.HumanoidRootPart
                        local RootPos, RootVis = camera:WorldToViewportPoint(rp.Position)
                        local HeadPos = camera:WorldToViewportPoint(rp.Position + Vector3.new(0, 0.5, 0))
                        local LegPos = camera:WorldToViewportPoint(rp.Position - Vector3.new(0, 3, 0))
                        if RootVis then
                            local size = Vector2.new(1000 / RootPos.Z, HeadPos.Y - LegPos.Y)
                            sq.Size = size
                            sq.Position = Vector2.new(RootPos.X - size.X / 2, RootPos.Y - size.Y / 2)
                            sq.Color = (beast and plr == beast) and ESPColors.SquareBeast or ESPColors.SquareSurvivor
                            sq.Visible = true
                        else sq.Visible = false end
                    elseif sq then sq.Visible = false end
                end
            end)
        else
            for plr, sq in pairs(playerSquareCache) do pcall(function() sq:Remove() end) playerSquareCache[plr] = nil end
            if playerSquareConnections.loop then playerSquareConnections.loop:Disconnect() playerSquareConnections.loop = nil end
            if playerSquareConnections.added then playerSquareConnections.added:Disconnect() playerSquareConnections.added = nil end
            if playerSquareConnections.removing then playerSquareConnections.removing:Disconnect() playerSquareConnections.removing = nil end
        end
    end)

    local playerLine = false
    local playerLineCache = {}
    local playerLineConnections = {}
    CreateToggle(espContent, "Trace Line", false, function(state)
        playerLine = state
        local lplr = Players.LocalPlayer
        local camera = workspace.CurrentCamera
        local function clearLine(plr)
            if playerLineCache[plr] then
                pcall(function() playerLineCache[plr]:Remove() end)
                playerLineCache[plr] = nil
            end
        end
        local function createLine(plr)
            if plr == lplr then return end
            if playerLineCache[plr] then pcall(function() playerLineCache[plr]:Remove() end) end
            local ln = Drawing.new("Line") ln.Visible = false ln.Color = Color3.new(0, 255, 0) ln.Thickness = 1 ln.Transparency = 1
            playerLineCache[plr] = ln
        end
        if state then
            for _, plr in ipairs(Players:GetPlayers()) do createLine(plr) end
            playerLineConnections.added = Players.PlayerAdded:Connect(createLine)
            playerLineConnections.removing = Players.PlayerRemoving:Connect(function(plr) clearLine(plr) end)
            local acc = 0
            playerLineConnections.loop = RunService.RenderStepped:Connect(function(dt)
                acc += dt
                if acc < 0.05 then return end
                acc = 0
                local beast = getBeast()
                for _, plr in ipairs(Players:GetPlayers()) do
                    local ln = playerLineCache[plr]
                    if ln and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") and plr.Character:FindFirstChild("Humanoid") and plr.Character.Humanoid.Health > 0 then
                        local vec, onScreen = camera:WorldToViewportPoint(plr.Character.HumanoidRootPart.Position)
                        if onScreen then
                            ln.From = Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y)
                            ln.To = Vector2.new(vec.X, vec.Y)
                            ln.Color = (beast and plr == beast) and ESPColors.LineBeast or ESPColors.LineSurvivor
                            ln.Visible = true
                        else ln.Visible = false end
                    elseif ln then ln.Visible = false end
                end
            end)
        else
            for plr, ln in pairs(playerLineCache) do pcall(function() ln:Remove() end) playerLineCache[plr] = nil end
            if playerLineConnections.loop then playerLineConnections.loop:Disconnect() playerLineConnections.loop = nil end
            if playerLineConnections.added then playerLineConnections.added:Disconnect() playerLineConnections.added = nil end
            if playerLineConnections.removing then playerLineConnections.removing:Disconnect() playerLineConnections.removing = nil end
        end
    end)

    local beastConnections = {}
    local beastIlluminationEnabled = false
    local function clearGlow(char)
        if not char then return end
        local head = char:FindFirstChild("Head")
        if head then local g = head:FindFirstChild("BeastGlow") if g then g:Destroy() end end
    end
    local function applyGlow(char)
        if not char then return end
        local head = char:FindFirstChild("Head")
        if not head then return end
        local function update()
            local bp = char:FindFirstChild("BeastPowers")
            local glow = head:FindFirstChild("BeastGlow")
            if bp then
                if not glow then glow = Instance.new("PointLight") glow.Name = "BeastGlow" glow.Color = Color3.fromRGB(0, 255, 255) glow.Brightness = 8 glow.Range = 25 glow.Parent = head end
            else if glow then glow:Destroy() end end
        end
        update()
        table.insert(beastConnections, char.ChildAdded:Connect(update))
        table.insert(beastConnections, char.ChildRemoved:Connect(update))
    end
    CreateToggle(espContent, "Beast GlowUp", false, function(enabled)
        beastIlluminationEnabled = enabled
        for _, c in ipairs(beastConnections) do c:Disconnect() end
        beastConnections = {}
        if not enabled then for _, plr in ipairs(Players:GetPlayers()) do if plr.Character then clearGlow(plr.Character) end end return end
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr.Character then applyGlow(plr.Character) end
            table.insert(beastConnections, plr.CharacterAdded:Connect(function(char) if beastIlluminationEnabled then applyGlow(char) end end))
        end
    end)

    local boxFillH, contentFillH = CreateGroupbox(rightColH, "Color Customization")
    boxFillH.LayoutOrder = 2
    CreateColorPicker(contentFillH, "Beast Fill Color", estilos.Beast.Fill.FillColor, function(c)
        estilos.Beast.Fill.FillColor = c
        estilos.Beast.Outline.FillColor = c
    end, 1, "BeastFill")
    CreateColorPicker(contentFillH, "Survivor Fill Color", estilos.Player.Fill.FillColor, function(c)
        estilos.Player.Fill.FillColor = c
        estilos.Player.Outline.FillColor = c
    end, 2, "SurvivorFill")
    CreateColorPicker(contentFillH, "Freezepod Fill Color", estilos.Capsule.Fill.FillColor, function(c)
        estilos.Capsule.Fill.FillColor = c
        estilos.Capsule.Outline.FillColor = c
    end, 3, "FreezepodFill")
    CreateColorPicker(contentFillH, "Computer Fill Color", estilos.ComputerBlue.Fill.FillColor, function(c)
        estilos.ComputerBlue.Fill.FillColor = c
        estilos.ComputerRed.Fill.FillColor = c
        estilos.ComputerGreen.Fill.FillColor = c
    end, 4, "ComputerFill")
    CreateColorPicker(contentFillH, "Door Fill Color", estilos.DoorOpen.Fill.FillColor, function(c)
        estilos.DoorOpen.Fill.FillColor = c
        estilos.DoorClose.Fill.FillColor = c
    end, 5, "DoorFill")
    CreateColorPicker(contentFillH, "Charms Survivor", ESPColors.CharmsSurvivor, function(c) ESPColors.CharmsSurvivor = c end, 6, "CharmsSurvivor")
    CreateColorPicker(contentFillH, "Charms Beast", ESPColors.CharmsBeast, function(c) ESPColors.CharmsBeast = c end, 7, "CharmsBeast")
    CreateResetButton(contentFillH, "Reset All Fill", 99, function()
        if pickerSetters["Beast Fill Color"] then pickerSetters["Beast Fill Color"](DEFAULTS.BeastFill) end
        if pickerSetters["Survivor Fill Color"] then pickerSetters["Survivor Fill Color"](DEFAULTS.SurvivorFill) end
        if pickerSetters["Freezepod Fill Color"] then pickerSetters["Freezepod Fill Color"](DEFAULTS.FreezepodFill) end
        if pickerSetters["Computer Fill Color"] then pickerSetters["Computer Fill Color"](DEFAULTS.ComputerFill) end
        if pickerSetters["Door Fill Color"] then pickerSetters["Door Fill Color"](DEFAULTS.DoorFill) end
        if pickerSetters["Charms Survivor"] then pickerSetters["Charms Survivor"](DEFAULTS.CharmsSurvivor) end
        if pickerSetters["Charms Beast"] then pickerSetters["Charms Beast"](DEFAULTS.CharmsBeast) end
        if transpSetters["BeastFill"] then transpSetters["BeastFill"](DEFAULT_TRANSP.BeastFill) end
        if transpSetters["SurvivorFill"] then transpSetters["SurvivorFill"](DEFAULT_TRANSP.SurvivorFill) end
        if transpSetters["FreezepodFill"] then transpSetters["FreezepodFill"](DEFAULT_TRANSP.FreezepodFill) end
        if transpSetters["ComputerFill"] then transpSetters["ComputerFill"](DEFAULT_TRANSP.ComputerFill) end
        if transpSetters["DoorFill"] then transpSetters["DoorFill"](DEFAULT_TRANSP.DoorFill) end
        if transpSetters["CharmsSurvivor"] then transpSetters["CharmsSurvivor"](DEFAULT_TRANSP.CharmsSurvivor) end
        if transpSetters["CharmsBeast"] then transpSetters["CharmsBeast"](DEFAULT_TRANSP.CharmsBeast) end
        estilos.DoorClose.Fill.FillColor = DEFAULTS.DoorFillClose
        estilos.DoorClose.Outline.FillColor = DEFAULTS.DoorFillClose
        SaveColors()
    end)
end

do
    local settingsPageP = pages["Visual"]
    local TweenService = game:GetService("TweenService")
    local UIS = game:GetService("UserInputService")
    local Camera = workspace.CurrentCamera

    local columnsP = Instance.new("Frame", settingsPageP)
    columnsP.Size = UDim2.new(1, 0, 0, 0)
    columnsP.AutomaticSize = Enum.AutomaticSize.Y
    columnsP.BackgroundTransparency = 1

    local leftColP = Instance.new("Frame", columnsP)
    leftColP.Size = UDim2.new(0.5, -15, 0, 0)
    leftColP.AutomaticSize = Enum.AutomaticSize.Y
    leftColP.BackgroundTransparency = 1
    Instance.new("UIListLayout", leftColP).Padding = UDim.new(0, 10)

    local rightColP = Instance.new("Frame", columnsP)
    rightColP.Size = UDim2.new(0.5, -12, 0, 0)
    rightColP.Position = UDim2.new(0.5, 1, 0, 0)
    rightColP.AutomaticSize = Enum.AutomaticSize.Y
    rightColP.BackgroundTransparency = 1
    Instance.new("UIListLayout", rightColP).Padding = UDim.new(0, 10)

    local function MakeDivider(parent)
        local line = Instance.new("Frame", parent)
        line.Size = UDim2.new(1, 0, 0, 1)
        line.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
        line.BackgroundTransparency = 0.5
        line.BorderSizePixel = 0
    end

    do
        local p = Players.LocalPlayer
        local data = {
            on = false,
            name = "MaybeKayque",
            level = 100,
            icon = "",
            n = nil, l = nil, i = nil,
            orig = {}
        }

        local icons = {
            VIP = "rbxassetid://1188562340",
            QA = "rbxassetid://18940008283",
            CON = "rbxassetid://18940005647",
            Casey = "rbxassetid://131476591459702",
            DEV = "rbxassetid://18940006678",
            MrWindy = "rbxassetid://18937953345",
            MOD = "rbxassetid://105155010224102"
        }

        local function setup()
            local success, frame = pcall(function()
                return p.PlayerGui:WaitForChild("ScreenGui").PlayerNamesFrame:WaitForChild(p.Name.. "PlayerFrame")
            end)
            if not success or not frame then return end

            data.n = frame.NameLabel
            data.l = frame.LevelLabel
            for _, v in ipairs(frame:GetDescendants()) do
                if v:IsA("ImageLabel") or v:IsA("ImageButton") then
                    data.i = v
                    data.i.BackgroundTransparency = 1
                    break
                end
            end

            data.orig.n = data.n.Text
            data.orig.l = data.l.Text
            data.orig.i = data.i and data.i.Image
        end

        local function apply()
            if not data.n then setup() end
            if not data.n then return end

            if data.on then
                data.n.Text = data.name
                data.l.Text = tostring(data.level)
                if data.i and data.icon ~= "" then
                    data.i.Image = data.icon
                    data.i.BackgroundTransparency = 1
                end
            else
                data.n.Text = data.orig.n
                data.l.Text = data.orig.l
                if data.i and data.orig.i then data.i.Image = data.orig.i end
            end
        end

        RunService.RenderStepped:Connect(function()
            if data.on and data.n then
                data.n.Text = data.name
                data.l.Text = tostring(data.level)
                if data.i and data.icon ~= "" then
                    data.i.Image = data.icon
                    data.i.BackgroundTransparency = 1
                end
            end
        end)

        task.spawn(setup)

        local boxNick, contentNick = CreateGroupbox(leftColP, "Player Spoof")
        boxNick.BackgroundColor3 = Color3.fromRGB(45,45,45)
        boxNick.BackgroundTransparency = 1
        boxNick.ClipsDescendants = false
        local corner = boxNick:FindFirstChildOfClass("UICorner")
        if corner then corner.CornerRadius = UDim.new(0,12) end
        local stroke = boxNick:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke", boxNick)
        stroke.Color = Color3.fromRGB(80,80,80)
        stroke.Transparency = 0.55
        stroke.Thickness = 1

        CreateToggle(contentNick, "Hide Username", false, function(state)
            data.on = state
            apply()
        end)

        MakeDivider(contentNick)

        local function CreateInput(text, default, callback)
            local holder = Instance.new("Frame", contentNick)
            holder.Size = UDim2.new(1, 0, 0, 48)
            holder.BackgroundTransparency = 1

            local label = Instance.new("TextLabel", holder)
            label.Size = UDim2.new(1, 0, 0, 18)
            label.BackgroundTransparency = 1
            label.Text = text
            label.Font = Enum.Font.GothamBold
            label.TextSize = 13
            label.TextColor3 = Color3.fromRGB(220,220,220)
            label.TextXAlignment = Enum.TextXAlignment.Left

            local box = Instance.new("TextBox", holder)
            box.Size = UDim2.new(1, 0, 0, 26)
            box.Position = UDim2.new(0, 0, 0, 20)
            box.BackgroundColor3 = Color3.fromRGB(55,55,55)
            box.BackgroundTransparency = 0.65
            box.TextColor3 = Color3.fromRGB(220,220,220)
            box.Font = Enum.Font.Gotham
            box.TextSize = 13
            box.Text = default
            box.TextXAlignment = Enum.TextXAlignment.Center
            box.ClearTextOnFocus = false
            Instance.new("UICorner", box).CornerRadius = UDim.new(0,12)
            local boxStroke = Instance.new("UIStroke", box)
            boxStroke.Color = Color3.fromRGB(120,120,120)
            boxStroke.Transparency = 0.7
            boxStroke.Thickness = 1

            box.FocusLost:Connect(function(enter)
                if enter then callback(box.Text) end
            end)
        end

        CreateInput("Username", "MaybeKayque", function(v)
            data.name = v
            if data.on then apply() end
        end)

        MakeDivider(contentNick)

        CreateInput("Level", "100", function(v)
            data.level = tonumber(v) or 100
            if data.on then apply() end
        end)

        MakeDivider(contentNick)

        do
            local holder = Instance.new("Frame", contentNick)
            holder.Size = UDim2.new(1, 0, 0, 48)
            holder.BackgroundTransparency = 1
            holder.ClipsDescendants = false
            holder.ZIndex = 5

            local label = Instance.new("TextLabel", holder)
            label.Size = UDim2.new(1, 0, 0, 18)
            label.BackgroundTransparency = 1
            label.Text = "Icon"
            label.Font = Enum.Font.GothamBold
            label.TextSize = 13
            label.TextColor3 = Color3.fromRGB(220,220,220)
            label.TextXAlignment = Enum.TextXAlignment.Left

            local btn = Instance.new("TextButton", holder)
            btn.Size = UDim2.new(1, 0, 0, 26)
            btn.Position = UDim2.new(0, 0, 0, 20)
            btn.BackgroundColor3 = Color3.fromRGB(45,45,45)
            btn.BackgroundTransparency = 0.65
            btn.TextColor3 = Color3.fromRGB(220,220,220)
            btn.Font = Enum.Font.GothamBold
            btn.TextSize = 13
            btn.Text = " None"
            btn.TextXAlignment = Enum.TextXAlignment.Left
            btn.ZIndex = 5
            Instance.new("UICorner", btn).CornerRadius = UDim.new(0,8)
            Instance.new("UIStroke", btn).Color = Color3.fromRGB(80,80,80)

            local arrow = Instance.new("TextLabel", btn)
            arrow.Size = UDim2.new(0, 20, 1, 0)
            arrow.Position = UDim2.new(1, -25, 0, 0)
            arrow.BackgroundTransparency = 1
            arrow.Text = "▼"
            arrow.Font = Enum.Font.GothamBold
            arrow.TextSize = 12
            arrow.TextColor3 = Color3.fromRGB(180,180,180)

            local frame = Instance.new("ScrollingFrame", boxNick)
            frame.Size = UDim2.new(1, -20, 0, 0)
            frame.Position = UDim2.new(0, 10, 0, holder.AbsolutePosition.Y - boxNick.AbsolutePosition.Y + 48)
            frame.BackgroundColor3 = Color3.fromRGB(35,35,35)
            frame.BorderSizePixel = 0
            frame.ScrollBarThickness = 4
            frame.Visible = false
            frame.ZIndex = 20
            frame.ClipsDescendants = true
            Instance.new("UICorner", frame).CornerRadius = UDim.new(0,8)
            Instance.new("UIStroke", frame).Color = Color3.fromRGB(80,80,80)

            local list = Instance.new("UIListLayout", frame)
            list.Padding = UDim.new(0, 2)

            local iconList = {"None","VIP","QA","CON","Casey","DEV","MrWindy","MOD"}
            local open = false

            for _, iconName in ipairs(iconList) do
                local opt = Instance.new("TextButton", frame)
                opt.Size = UDim2.new(1, -8, 0, 26)
                opt.BackgroundColor3 = Color3.fromRGB(6,6,6)
                opt.BackgroundTransparency = 0.65
                opt.TextColor3 = Color3.fromRGB(220,220,220)
                opt.Font = Enum.Font.Gotham
                opt.TextSize = 13
                opt.Text = " ".. iconName
                opt.TextXAlignment = Enum.TextXAlignment.Left
                opt.ZIndex = 21
                Instance.new("UICorner", opt).CornerRadius = UDim.new(0,6)

                opt.MouseButton1Click:Connect(function()
                    btn.Text = " ".. iconName
                    data.icon = (iconName == "None" and "" or icons[iconName])
                    if data.on then apply() end
                    TweenService:Create(arrow, TweenInfo.new(0.2), {Rotation = 0}):Play()
                    TweenService:Create(frame, TweenInfo.new(0.2, Enum.EasingStyle.Quad), {Size = UDim2.new(1, -20, 0, 0)}):Play()
                    task.wait(0.2)
                    frame.Visible = false
                    open = false
                end)
            end

            btn.MouseButton1Click:Connect(function()
                open = not open
                if open then
                    frame.Visible = true
                    frame.CanvasSize = UDim2.new(0, 0, 0, list.AbsoluteContentSize.Y + 4)
                    frame.Position = UDim2.new(0, 10, 0, holder.AbsolutePosition.Y - boxNick.AbsolutePosition.Y + 48)
                    TweenService:Create(arrow, TweenInfo.new(0.2), {Rotation = 180}):Play()
                    TweenService:Create(frame, TweenInfo.new(0.2, Enum.EasingStyle.Quad), {Size = UDim2.new(1, -20, 0, 120)}):Play()
                else
                    TweenService:Create(arrow, TweenInfo.new(0.2), {Rotation = 0}):Play()
                    TweenService:Create(frame, TweenInfo.new(0.2, Enum.EasingStyle.Quad), {Size = UDim2.new(1, -20, 0, 0)}):Play()
                    task.wait(0.2)
                    frame.Visible = false
                end
            end)
        end
    end

local icons = {
    ["Default"] = "",
    Casey = "rbxassetid://131476591459702",
    VIP = "rbxassetid://1188562340",
    QA = "rbxassetid://18940008283",
    CON = "rbxassetid://18940005647",
    DEV = "rbxassetid://18940006678",
    MrWindy = "rbxassetid://18937953345",
    MOD = "rbxassetid://105155010224102"
}

do
    local boxTarget, contentTarget = CreateGroupbox(leftColP, "Target Nick")
    boxTarget.BackgroundTransparency = 1

    local scroll = Instance.new("ScrollingFrame", contentTarget)
    scroll.Size = UDim2.new(1, 0, 0, 320)
    scroll.BackgroundTransparency = 1
    scroll.ScrollBarThickness = 3
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scroll.ClipsDescendants = true
    Instance.new("UIListLayout", scroll).Padding = UDim.new(0, 8)

    local targetData = {}
    local playerCards = {}

    local function EnsureIconFrame(parent)
        local iconFrame = parent:FindFirstChild("IconFrame")
        if not iconFrame then
            iconFrame = Instance.new("Frame", parent)
            iconFrame.Name = "IconFrame"
            iconFrame.Size = UDim2.new(0, 20, 0, 20)
            iconFrame.Position = UDim2.new(0, 0, 0.5, -10)
            iconFrame.BackgroundTransparency = 1
            iconFrame.LayoutOrder = -1
            iconFrame.ZIndex = 5
        end
        return iconFrame
    end

    local function SetIcon(parent, iconId)
        local iconFrame = EnsureIconFrame(parent)
        iconFrame:ClearAllChildren()
        if iconId and iconId ~= "" then
            local iconImg = Instance.new("ImageLabel", iconFrame)
            iconImg.Size = UDim2.new(1, 0, 1, 0)
            iconImg.Image = iconId
            iconImg.BackgroundTransparency = 1
            iconImg.ZIndex = 6
        end
    end

    local function ResetPlayerVisuals(plr, origName, origLevel)
        local plrGui = Players.LocalPlayer:FindFirstChild("PlayerGui")
        if not plrGui then return end
        local screenGui = plrGui:FindFirstChild("ScreenGui")
        if not screenGui then return end

        local topBar = screenGui:FindFirstChild("PlayerNamesFrame")
        if topBar then
            for _, frame in ipairs(topBar:GetChildren()) do
                if frame.Name == plr.Name.. "PlayerFrame" then
                    if frame:FindFirstChild("NameLabel") then frame.NameLabel.Text = origName end
                    if frame:FindFirstChild("LevelLabel") then frame.LevelLabel.Text = tostring(origLevel) end
                    if frame:FindFirstChild("IconFrame") then frame.IconFrame:Destroy() end
                end
            end
        end

        local lb = screenGui:FindFirstChild("LeaderboardFrame")
        if lb then
            for _, entry in ipairs(lb:GetChildren()) do
                if entry:IsA("Frame") and entry:FindFirstChild("NameLabel") then
                    if entry.NameLabel.Text:find(plr.Name) or entry.NameLabel.Text:find(origName) then
                        entry.NameLabel.Text = origName
                        if entry:FindFirstChild("LevelLabel") then entry.LevelLabel.Text = tostring(origLevel) end
                        if entry:FindFirstChild("IconFrame") then entry.IconFrame:Destroy() end
                    end
                end
            end
        end
    end

    local function ForceUpdate()
        local plrGui = Players.LocalPlayer:WaitForChild("PlayerGui")
        local screenGui = plrGui:FindFirstChild("ScreenGui")
        if not screenGui then return end

        local topBar = screenGui:FindFirstChild("PlayerNamesFrame")
        local lb = screenGui:FindFirstChild("LeaderboardFrame")

        for userId, data in pairs(targetData) do
            local plr = Players:GetPlayerByUserId(userId)
            if not plr then continue end
            if not data.on then continue end

            local displayName = data.name ~= "" and data.name or data.origName
            local displayLevel = data.level ~= "" and data.level or data.origLevel
            local iconToUse = data.icon ~= "Nenhum" and icons[data.icon] or nil

            if topBar then
                for _, frame in ipairs(topBar:GetChildren()) do
                    if frame.Name == plr.Name.. "PlayerFrame" then
                        if frame:FindFirstChild("NameLabel") then frame.NameLabel.Text = displayName end
                        if frame:FindFirstChild("LevelLabel") then frame.LevelLabel.Text = tostring(displayLevel) end
                        SetIcon(frame, iconToUse)
                    end
                end
            end

            if lb then
                for _, entry in ipairs(lb:GetChildren()) do
                    if entry:IsA("Frame") and entry:FindFirstChild("NameLabel") then
                        local entryName = entry.NameLabel.Text:match("^(%S+)")
                        if entryName == plr.Name or entryName == data.origName then
                            entry.NameLabel.Text = displayName
                            if entry:FindFirstChild("LevelLabel") then entry.LevelLabel.Text = tostring(displayLevel) end
                            SetIcon(entry, iconToUse)
                        end
                    end
                end
            end
        end
    end
    RunService.RenderStepped:Connect(ForceUpdate)

    local function DestroyPlayerCard(userId)
        if playerCards[userId] then
            playerCards[userId]:Destroy()
            playerCards[userId] = nil
        end
        targetData[userId] = nil
    end

    local function CreatePlayerCard(targetPlayer)
        if targetData[targetPlayer.UserId] then return end

        local card = Instance.new("Frame", scroll)
        card.Name = targetPlayer.Name
        card.Size = UDim2.new(1, -4, 0, 155)
        card.BackgroundTransparency = 1
        card.BorderSizePixel = 0
        card.ClipsDescendants = true
        Instance.new("UICorner", card).CornerRadius = UDim.new(0,10)
        Instance.new("UIStroke", card).Color = Color3.fromRGB(80,80,80)

        playerCards[targetPlayer.UserId] = card
        targetData[targetPlayer.UserId] = {on = false, name = "", level = "", icon = "Default", origName = targetPlayer.Name, origLevel = "1"}

        local header = Instance.new("Frame", card)
        header.Size = UDim2.new(1, -10, 0, 26)
        header.Position = UDim2.new(0, 10, 0, 8)
        header.BackgroundTransparency = 1

        local avatar = Instance.new("ImageLabel", header)
        avatar.Size = UDim2.new(0, 26, 0, 26)
        avatar.Image = Players:GetUserThumbnailAsync(targetPlayer.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
        Instance.new("UICorner", avatar).CornerRadius = UDim.new(0,6)

        local nameLabel = Instance.new("TextLabel", header)
        nameLabel.Size = UDim2.new(1, -80, 1, 0)
        nameLabel.Position = UDim2.new(0, 32, 0, 0)
        nameLabel.BackgroundTransparency = 1
        nameLabel.Text = targetPlayer.Name
        nameLabel.Font = Enum.Font.GothamBold
        nameLabel.TextSize = 13
        nameLabel.TextColor3 = Color3.fromRGB(220,220,220)
        nameLabel.TextXAlignment = Enum.TextXAlignment.Left
        nameLabel.TextTruncate = Enum.TextTruncate.AtEnd

        CreateToggle(header, "", false, function(state)
            local data = targetData[targetPlayer.UserId]
            if not data then return end
            data.on = state
            pcall(function()
                if state then
                    ReplicatedStorage.SetPlayerNickname:FireServer(targetPlayer.UserId, data.name, data.level)
                else
                    ReplicatedStorage.SetPlayerNickname:FireServer(targetPlayer.UserId, data.origName, data.origLevel)
                    ResetPlayerVisuals(targetPlayer, data.origName, data.origLevel)
                end
            end)
        end)

        local nickLabel = Instance.new("TextLabel", card)
        nickLabel.Size = UDim2.new(1, -20, 0, 14)
        nickLabel.Position = UDim2.new(0, 10, 0, 36)
        nickLabel.BackgroundTransparency = 1
        nickLabel.Text = "Nick"
        nickLabel.TextColor3 = Color3.fromRGB(180,180,180)
        nickLabel.Font = Enum.Font.Gotham
        nickLabel.TextSize = 11
        nickLabel.TextXAlignment = Enum.TextXAlignment.Left

        local nickBox = Instance.new("TextBox", card)
        nickBox.Size = UDim2.new(1, -20, 0, 24)
        nickBox.Position = UDim2.new(0, 10, 0, 50)
        nickBox.BackgroundColor3 = Color3.fromRGB(40,40,40)
        nickBox.BackgroundTransparency = 0.3
        nickBox.PlaceholderText = "Nick"
        nickBox.Text = ""
        nickBox.TextColor3 = Color3.fromRGB(220,220,220)
        nickBox.Font = Enum.Font.GothamBold
        nickBox.TextSize = 13
        nickBox.TextXAlignment = Enum.TextXAlignment.Center
        nickBox.ClearTextOnFocus = false
        Instance.new("UICorner", nickBox).CornerRadius = UDim.new(0,6)
        Instance.new("UIStroke", nickBox).Color = Color3.fromRGB(60,60,60)

        nickBox.FocusLost:Connect(function(enter)
            if enter then
                local data = targetData[targetPlayer.UserId]
                if data then
                    data.name = nickBox.Text
                    if data.on then
                        ReplicatedStorage.SetPlayerNickname:FireServer(targetPlayer.UserId, nickBox.Text, data.level)
                    end
                end
            end
        end)

        local levelLabel = Instance.new("TextLabel", card)
        levelLabel.Size = UDim2.new(1, -20, 0, 14)
        levelLabel.Position = UDim2.new(0, 10, 0, 76)
        levelLabel.BackgroundTransparency = 1
        levelLabel.Text = "Level"
        levelLabel.TextColor3 = Color3.fromRGB(180,180,180)
        levelLabel.Font = Enum.Font.Gotham
        levelLabel.TextSize = 11
        levelLabel.TextXAlignment = Enum.TextXAlignment.Left

        local levelBox = Instance.new("TextBox", card)
        levelBox.Size = UDim2.new(1, -20, 0, 24)
        levelBox.Position = UDim2.new(0, 10, 0, 90)
        levelBox.BackgroundColor3 = Color3.fromRGB(40,40,40)
        levelBox.BackgroundTransparency = 0.3
        levelBox.PlaceholderText = "Level"
        levelBox.Text = ""
        levelBox.TextColor3 = Color3.fromRGB(220,220,220)
        levelBox.Font = Enum.Font.GothamBold
        levelBox.TextSize = 13
        levelBox.TextXAlignment = Enum.TextXAlignment.Center
        levelBox.ClearTextOnFocus = false
        Instance.new("UICorner", levelBox).CornerRadius = UDim.new(0,6)
        Instance.new("UIStroke", levelBox).Color = Color3.fromRGB(60,60,60)

        levelBox.FocusLost:Connect(function(enter)
            if enter then
                local data = targetData[targetPlayer.UserId]
                if data then
                    data.level = levelBox.Text
                    if data.on then
                        ReplicatedStorage.SetPlayerNickname:FireServer(targetPlayer.UserId, data.name, levelBox.Text)
                    end
                end
            end
        end)

        local iconLabel = Instance.new("TextLabel", card)
        iconLabel.Size = UDim2.new(1, -20, 0, 14)
        iconLabel.Position = UDim2.new(0, 10, 0, 116)
        iconLabel.BackgroundTransparency = 1
        iconLabel.Text = "Icon"
        iconLabel.TextColor3 = Color3.fromRGB(180,180,180)
        iconLabel.Font = Enum.Font.Gotham
        iconLabel.TextSize = 11
        iconLabel.TextXAlignment = Enum.TextXAlignment.Left

        local iconDropdown = Instance.new("TextButton", card)
        iconDropdown.Size = UDim2.new(1, -20, 0, 24)
        iconDropdown.Position = UDim2.new(0, 10, 0, 130)
        iconDropdown.BackgroundColor3 = Color3.fromRGB(40,40,40)
        iconDropdown.BackgroundTransparency = 0.3
        iconDropdown.Text = "Icon: Default"
        iconDropdown.TextColor3 = Color3.fromRGB(220,220,220)
        iconDropdown.Font = Enum.Font.GothamBold
        iconDropdown.TextSize = 12
        iconDropdown.TextXAlignment = Enum.TextXAlignment.Center
        Instance.new("UICorner", iconDropdown).CornerRadius = UDim.new(0,6)
        Instance.new("UIStroke", iconDropdown).Color = Color3.fromRGB(60,60,60)

        local iconListFrame = Instance.new("ScrollingFrame", card)
        iconListFrame.Size = UDim2.new(1, -20, 0, 0)
        iconListFrame.Position = UDim2.new(0, 10, 0, 156)
        iconListFrame.BackgroundColor3 = Color3.fromRGB(35,35,35)
        iconListFrame.BackgroundTransparency = 0.1
        iconListFrame.ClipsDescendants = true
        iconListFrame.ScrollBarThickness = 2
        iconListFrame.CanvasSize = UDim2.new(0, 0, 0, 192)
        iconListFrame.ScrollingDirection = Enum.ScrollingDirection.Y
        Instance.new("UICorner", iconListFrame).CornerRadius = UDim.new(0,6)
        Instance.new("UIStroke", iconListFrame).Color = Color3.fromRGB(60,60,60)
        Instance.new("UIListLayout", iconListFrame).Padding = UDim.new(0, 0)

        local iconOrder = {"Nenhum", "Casey", "VIP", "QA", "CON", "DEV", "MrWindy", "MOD"}
        local dropdownOpen = false
        for _, iconName in ipairs(iconOrder) do
            local btn = Instance.new("TextButton", iconListFrame)
            btn.Size = UDim2.new(1, 0, 0, 24)
            btn.BackgroundTransparency = 1
            btn.Text = iconName
            btn.TextColor3 = Color3.fromRGB(150,150,150)
            btn.Font = Enum.Font.Gotham
            btn.TextSize = 12
            btn.TextXAlignment = Enum.TextXAlignment.Center

            btn.MouseEnter:Connect(function()
                btn.BackgroundColor3 = Color3.fromRGB(50,50,50)
                btn.BackgroundTransparency = 0.5
                btn.TextColor3 = Color3.fromRGB(220,220,220)
            end)
            btn.MouseLeave:Connect(function()
                btn.BackgroundTransparency = 1
                btn.TextColor3 = Color3.fromRGB(150,150,150)
            end)

            btn.MouseButton1Click:Connect(function()
                local data = targetData[targetPlayer.UserId]
                if data then
                    data.icon = iconName
                    iconDropdown.Text = "Icon: "..iconName
                end
                card:TweenSize(UDim2.new(1, -4, 0, 155), "Out", "Quad", 0.15, true)
                iconListFrame:TweenSize(UDim2.new(1, -20, 0, 0), "Out", "Quad", 0.15, true)
                dropdownOpen = false
            end)
        end

        iconDropdown.MouseButton1Click:Connect(function()
            dropdownOpen = not dropdownOpen
            if dropdownOpen then
                card:TweenSize(UDim2.new(1, -4, 0, 300), "Out", "Quad", 0.15, true)
                iconListFrame:TweenSize(UDim2.new(1, -20, 0, 120), "Out", "Quad", 0.15, true)
            else
                card:TweenSize(UDim2.new(1, -4, 0, 155), "Out", "Quad", 0.15, true)
                iconListFrame:TweenSize(UDim2.new(1, -20, 0, 0), "Out", "Quad", 0.15, true)
            end
        end)
    end

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= Players.LocalPlayer then CreatePlayerCard(plr) end
    end

    Players.PlayerAdded:Connect(CreatePlayerCard)
    Players.PlayerRemoving:Connect(function(plr)
        DestroyPlayerCard(plr.UserId)
    end)
end

    do
        local boxFOV, contentFOV = CreateGroupbox(rightColP, "Câmera")
        boxFOV.BackgroundColor3 = Color3.fromRGB(25,25,25)
        boxFOV.BackgroundTransparency = 1
        boxFOV.BorderSizePixel = 0
        boxFOV.Size = UDim2.new(1,0,0,190)
        boxFOV.ClipsDescendants = false
        Instance.new("UICorner", boxFOV).CornerRadius = UDim.new(0,8)
        contentFOV.ClipsDescendants = false

        local stroke = Instance.new("UIStroke")
        stroke.Color = Color3.fromRGB(70,70,70)
        stroke.Transparency = 0.8
        stroke.Thickness = 1
        stroke.Parent = boxFOV

        local FOVData = {Enabled = false, Value = 70}
        local stretchConn65, stretchConn7 = nil, nil

        CreateToggle(contentFOV, "Enable FOV", false, function(state)
            FOVData.Enabled = state
            if state then
                Camera.FieldOfView = FOVData.Value
            else
                Camera.FieldOfView = 70
            end
        end)

        local sliderFrame = Instance.new("Frame", contentFOV)
        sliderFrame.Size = UDim2.new(1,0,0,40)
        sliderFrame.BackgroundTransparency = 1

        local label = Instance.new("TextLabel", sliderFrame)
        label.Size = UDim2.new(1,-50,0,20)
        label.Position = UDim2.new(0,10,0,5)
        label.BackgroundTransparency = 1
        label.Text = "Field Of View"
        label.Font = Enum.Font.GothamBold
        label.TextSize = 13
        label.TextColor3 = Color3.fromRGB(235,235,235)
        label.TextXAlignment = Enum.TextXAlignment.Left

        local valueLabel = Instance.new("TextLabel", sliderFrame)
        valueLabel.Size = UDim2.new(0,40,0,20)
        valueLabel.Position = UDim2.new(1,-45,0,5)
        valueLabel.BackgroundTransparency = 1
        valueLabel.Text = "70"
        valueLabel.Font = Enum.Font.GothamBold
        valueLabel.TextSize = 13
        valueLabel.TextColor3 = Color3.fromRGB(235,235,235)
        valueLabel.TextXAlignment = Enum.TextXAlignment.Right

        local bar = Instance.new("TextButton", sliderFrame)
        bar.Size = UDim2.new(1,-20,0,5)
        bar.Position = UDim2.new(0,10,0,28)
        bar.BackgroundColor3 = Color3.fromRGB(50,50,55)
        bar.BorderSizePixel = 0
        bar.Text = ""
        bar.AutoButtonColor = false
        Instance.new("UICorner", bar).CornerRadius = UDim.new(0,3)

        local fill = Instance.new("Frame", bar)
        fill.Size = UDim2.new(0,0,1,0)
        fill.BackgroundColor3 = Color3.fromRGB(255,255,255)
        fill.BorderSizePixel = 0
        Instance.new("UICorner", fill).CornerRadius = UDim.new(0,3)

        local minFOV, maxFOV = 70, 120
        local dragging = false
        local function update(inputX)
            local scale = math.clamp((inputX - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
            local value = math.floor(minFOV + (maxFOV - minFOV) * scale + 0.5)
            TweenService:Create(fill, TweenInfo.new(0.08), {Size = UDim2.new(scale, 0, 1, 0)}):Play()
            valueLabel.Text = tostring(value)
            FOVData.Value = value
            if FOVData.Enabled then Camera.FieldOfView = value end
        end
        bar.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                update(input.Position.X)
            end
        end)
        UIS.InputChanged:Connect(function(input)
            if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                update(input.Position.X)
            end
        end)
        UIS.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = false
            end
        end)

        CreateToggle(contentFOV, "Stretch 0.65", false, function(state)
            if state then
                getgenv().Resolution = {[".gg/scripters"] = 0.65}
                if not stretchConn65 then
                    stretchConn65 = RunService.RenderStepped:Connect(function()
                        Camera.CFrame = Camera.CFrame * CFrame.new(0, 0, 0, 1, 0, 0, 0, 0.65, 0, 0, 0, 1)
                    end)
                end
            else
                if stretchConn65 then
                    stretchConn65:Disconnect()
                    stretchConn65 = nil
                end
            end
        end)

        CreateToggle(contentFOV, "Stretch 0.7", false, function(state)
            if state then
                getgenv().Resolution = {[".gg/scripters"] = 0.7}
                if not stretchConn7 then
                    stretchConn7 = RunService.RenderStepped:Connect(function()
                        Camera.CFrame = Camera.CFrame * CFrame.new(0, 0, 0, 1, 0, 0, 0, 0.7, 0, 0, 0, 1)
                    end)
                end
            else
                if stretchConn7 then
                    stretchConn7:Disconnect()
                    stretchConn7 = nil
                end
            end
        end)
    end

do
    local boxFOV, contentFOV = CreateGroupbox(rightColP, "Sensitivity")
    boxFOV.BackgroundColor3 = Color3.fromRGB(25,25,25)
    boxFOV.BackgroundTransparency = 1
    boxFOV.BorderSizePixel = 0
    boxFOV.Size = UDim2.new(1,0,0,270)
    boxFOV.ClipsDescendants = false
    Instance.new("UICorner", boxFOV).CornerRadius = UDim.new(0,8)
    contentFOV.ClipsDescendants = false

    local layout = contentFOV:FindFirstChildOfClass("UIListLayout")
    if layout then
        layout.SortOrder = Enum.SortOrder.LayoutOrder
        layout.Padding = UDim.new(0, 8)
    end

    local Players = game:GetService("Players")
    local player = Players.LocalPlayer
    local HttpService = game:GetService("HttpService")

    local function SaveSensitivity()
        pcall(function()
            local data = {}
            if isfile("FTF_Eclipse/config.json") then
                local ok, decoded = pcall(function()
                    return HttpService:JSONDecode(readfile("FTF_Eclipse/config.json"))
                end)
                if ok and decoded then data = decoded end
            end
            data.SensitivityX = _G.CameraSensitivityX
            data.SensitivityY = _G.CameraSensitivityY
            writefile("FTF_Eclipse/config.json", HttpService:JSONEncode(data))
        end)
    end

    local function LoadSensitivity()
        if isfile("FTF_Eclipse/config.json") then
            local ok, data = pcall(function()
                return HttpService:JSONDecode(readfile("FTF_Eclipse/config.json"))
            end)
            if ok and data then
                if data.SensitivityX then _G.CameraSensitivityX = data.SensitivityX end
                if data.SensitivityY then _G.CameraSensitivityY = data.SensitivityY end
            end
        end
        _G.CameraSensitivityX = _G.CameraSensitivityX or 1
        _G.CameraSensitivityY = _G.CameraSensitivityY or 1
    end

    LoadSensitivity()

    local CameraInput
    pcall(function()
        CameraInput = require(player.PlayerScripts.PlayerModule.CameraModule.CameraInput)
    end)

    if CameraInput then
        if _G.OriginalGetRotation then
            CameraInput.getRotation = _G.OriginalGetRotation
        end

        _G.OriginalGetRotation = CameraInput.getRotation

        CameraInput.getRotation = function(...)
            local rot = _G.OriginalGetRotation(...)
            return Vector2.new(rot.X * _G.CameraSensitivityX, rot.Y * _G.CameraSensitivityY)
        end

        local order = 0
        local function NextOrder()
            order += 1
            return order
        end

        local function CreateSliderRow(title, initial, onChange)
            local row = Instance.new("Frame", contentFOV)
            row.LayoutOrder = NextOrder()
            row.Size = UDim2.new(1, 0, 0, 32)
            row.BackgroundTransparency = 1
            row.ZIndex = 5

            local nameLabel = Instance.new("TextLabel", row)
            nameLabel.Size = UDim2.new(1, -40, 0, 16)
            nameLabel.Position = UDim2.new(0, 0, 0, 0)
            nameLabel.BackgroundTransparency = 1
            nameLabel.Text = title
            nameLabel.Font = CurrentFont or Enum.Font.GothamBold
            nameLabel.TextSize = 12
            nameLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
            nameLabel.TextXAlignment = Enum.TextXAlignment.Left
            nameLabel.ZIndex = 6

            local valueLabel = Instance.new("TextLabel", row)
            valueLabel.Size = UDim2.new(0, 40, 0, 16)
            valueLabel.Position = UDim2.new(1, -40, 0, 0)
            valueLabel.BackgroundTransparency = 1
            valueLabel.Text = string.format("%.1f", initial)
            valueLabel.Font = Enum.Font.GothamBold
            valueLabel.TextSize = 12
            valueLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
            valueLabel.TextXAlignment = Enum.TextXAlignment.Right
            valueLabel.ZIndex = 6

            local track = Instance.new("Frame", row)
            track.Size = UDim2.new(1, 0, 0, 4)
            track.Position = UDim2.new(0, 0, 0, 22)
            track.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
            track.BorderSizePixel = 0
            track.ZIndex = 6
            Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)

            local fill = Instance.new("Frame", track)
            fill.Size = UDim2.new(0, 0, 1, 0)
            fill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            fill.BorderSizePixel = 0
            fill.ZIndex = 7
            Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

            local current = initial
            local dragging = false

            local function UpdateVisual(v)
                local percent = (v - 0.1) / (5 - 0.1)
                fill.Size = UDim2.new(percent, 0, 1, 0)
            end

            local function Set(v)
                current = math.clamp(v, 0.1, 5)
                valueLabel.Text = string.format("%.1f", current)
                UpdateVisual(current)
                onChange(current)
                SaveSensitivity()
            end

            local function UpdateFromInput(input)
                local rel = (input.Position.X - track.AbsolutePosition.X) / track.AbsoluteSize.X
                local v = 0.1 + math.clamp(rel, 0, 1) * (5 - 0.1)
                Set(math.floor(v * 10 + 0.5) / 10)
            end

            track.InputBegan:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                    dragging = true
                    UpdateFromInput(input)
                end
            end)

            UIS.InputChanged:Connect(function(input)
                if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                    UpdateFromInput(input)
                end
            end)

            UIS.InputEnded:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                    dragging = false
                end
            end)

            UpdateVisual(current)
            return Set
        end

        local function CreateResetBtn(text)
            local btn = Instance.new("TextButton", contentFOV)
            btn.LayoutOrder = NextOrder()
            btn.Size = UDim2.new(1, 0, 0, 20)
            btn.BackgroundTransparency = 1
            btn.Text = text
            btn.Font = Enum.Font.GothamBold
            btn.TextSize = 12
            btn.TextColor3 = Color3.fromRGB(180, 180, 180)
            btn.TextXAlignment = Enum.TextXAlignment.Left
            btn.AutoButtonColor = false
            btn.ZIndex = 5
            return btn
        end

        local setX = CreateSliderRow("Sensitivity X", _G.CameraSensitivityX, function(v)
            _G.CameraSensitivityX = v
        end)

        local spacer = Instance.new("Frame", contentFOV)
        spacer.LayoutOrder = NextOrder()
        spacer.Size = UDim2.new(1, 0, 0, 2)
        spacer.BackgroundTransparency = 1

        local setY = CreateSliderRow("Sensitivity Y", _G.CameraSensitivityY, function(v)
            _G.CameraSensitivityY = v
        end)

        local spacer2 = Instance.new("Frame", contentFOV)
        spacer2.LayoutOrder = NextOrder()
        spacer2.Size = UDim2.new(1, 0, 0, 6)
        spacer2.BackgroundTransparency = 1

        local resetX = CreateResetBtn("Resetar X")
        resetX.MouseButton1Click:Connect(function() setX(1) end)

        local resetY = CreateResetBtn("Resetar Y")
        resetY.MouseButton1Click:Connect(function() setY(1) end)
    end
end
end

do
    local settingsPageP = pages["Progress"]
    local columnsP = Instance.new("Frame", settingsPageP)
    columnsP.Size = UDim2.new(1, 0, 0, 0)
    columnsP.AutomaticSize = Enum.AutomaticSize.Y
    columnsP.BackgroundTransparency = 1

    local leftColP = Instance.new("Frame", columnsP)
    leftColP.Size = UDim2.new(0.5, -15, 0, 0)
    leftColP.AutomaticSize = Enum.AutomaticSize.Y
    leftColP.BackgroundTransparency = 1
    Instance.new("UIListLayout", leftColP).Padding = UDim.new(0, 10)

    local rightColP = Instance.new("Frame", columnsP)
    rightColP.Size = UDim2.new(0.5, -12, 0, 0)
    rightColP.Position = UDim2.new(0.5, 1, 0, 0)
    rightColP.AutomaticSize = Enum.AutomaticSize.Y
    rightColP.BackgroundTransparency = 1
    Instance.new("UIListLayout", rightColP).Padding = UDim.new(0, 10)

    local box1P, content1P = CreateGroupbox(leftColP, "Action Timers")
    local boxTimerColors, contentTimerColors = CreateGroupbox(leftColP, "Timer Colors")
    boxTimerColors.LayoutOrder = 2
    local box2P, content2P = CreateGroupbox(rightColP, "Beast Indicators")
    local boxIndicatorColors, contentIndicatorColors = CreateGroupbox(rightColP, "Indicators Colors")
    boxIndicatorColors.LayoutOrder = 2
    for _, c in ipairs({contentTimerColors, contentIndicatorColors}) do
        local l = c:FindFirstChildOfClass("UIListLayout")
        if l then l.SortOrder = Enum.SortOrder.LayoutOrder end
    end

    local Http = game:GetService("HttpService")
    local SAVE_FILE = "TimerColors.json"
    local DEFAULT_COLORS = {
        ComputerColor = Color3.fromRGB(255, 255, 255),
        ExitColor = Color3.fromRGB(255, 170, 0),
        DoorColor = Color3.fromRGB(133, 88, 0),
        LifeColor = Color3.fromRGB(80, 160, 255),
        WalkspeedColor = Color3.fromRGB(255, 255, 255),
        GetUpColor = Color3.fromRGB(0, 255, 0),
        BeastPowerColor = Color3.fromRGB(255, 170, 0),
        BeastPowerV2Color = Color3.fromRGB(255, 255, 255),
        BeastSpawnColor = Color3.fromRGB(255, 255, 255),
    }
    local DEFAULT_TRANSP = { TimerTransparency = 0, IndicatorTransparency = 0 }
    local ComputerColor, ExitColor, DoorColor, LifeColor, WalkspeedColor
    local GetUpColor, BeastPowerColor, BeastPowerV2Color, BeastSpawnColor
    local TimerTransparency, IndicatorTransparency
    local function colorToTable(c)
        if not c then return {255, 255, 255} end
        return {math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5)}
    end
    local function tableToColor(t) if type(t) ~= "table" or not t[1] then return nil end return Color3.fromRGB(t[1], t[2], t[3]) end
    local function LoadColors()
        local data = nil
        pcall(function()
            if readfile and isfile and isfile(SAVE_FILE) then data = readfile(SAVE_FILE) end
        end)
        if data and data ~= "" then
            local ok2, decoded = pcall(function() return Http:JSONDecode(data) end)
            if ok2 and type(decoded) == "table" and next(decoded) then return decoded end
        end
        if getgenv().TimerColorsSaved and next(getgenv().TimerColorsSaved) then
            return getgenv().TimerColorsSaved
        end
        return {}
    end
    local Loaded = LoadColors()
    local function GetSaved(name, def)
        local c = Loaded[name] and tableToColor(Loaded[name])
        return c or def
    end
    local function GetSavedNum(name, def)
        local v = Loaded[name]
        if type(v) == "number" then return math.clamp(v, 0, 1) end
        return def
    end
    local function SaveColors()
        local toSave = {
            ComputerColor = colorToTable(ComputerColor),
            ExitColor = colorToTable(ExitColor),
            DoorColor = colorToTable(DoorColor),
            LifeColor = colorToTable(LifeColor),
            WalkspeedColor = colorToTable(WalkspeedColor),
            GetUpColor = colorToTable(GetUpColor),
            BeastPowerColor = colorToTable(BeastPowerColor),
            BeastPowerV2Color = colorToTable(BeastPowerV2Color),
            BeastSpawnColor = colorToTable(BeastSpawnColor),
            TimerTransparency = TimerTransparency or 0,
            IndicatorTransparency = IndicatorTransparency or 0,
        }
        getgenv().TimerColorsSaved = toSave
        local ok, encoded = pcall(function() return Http:JSONEncode(toSave) end)
        if ok and encoded then
            pcall(function() if writefile then writefile(SAVE_FILE, encoded) end end)
        end
    end

    local UIS_P = game:GetService("UserInputService")
    ComputerColor = GetSaved("ComputerColor", DEFAULT_COLORS.ComputerColor)
    ExitColor = GetSaved("ExitColor", DEFAULT_COLORS.ExitColor)
    DoorColor = GetSaved("DoorColor", DEFAULT_COLORS.DoorColor)
    LifeColor = GetSaved("LifeColor", DEFAULT_COLORS.LifeColor)
    WalkspeedColor = GetSaved("WalkspeedColor", DEFAULT_COLORS.WalkspeedColor)
    GetUpColor = GetSaved("GetUpColor", DEFAULT_COLORS.GetUpColor)
    BeastPowerColor = GetSaved("BeastPowerColor", DEFAULT_COLORS.BeastPowerColor)
    BeastPowerV2Color = GetSaved("BeastPowerV2Color", DEFAULT_COLORS.BeastPowerV2Color)
    BeastSpawnColor = GetSaved("BeastSpawnColor", DEFAULT_COLORS.BeastSpawnColor)
    TimerTransparency = GetSavedNum("TimerTransparency", 0)
    IndicatorTransparency = GetSavedNum("IndicatorTransparency", 0)
    local OnComputerColorChanged = nil
    local OnExitColorChanged = nil
    local OnDoorColorChanged = nil
    local OnLifeColorChanged = nil
    local OnWalkspeedColorChanged = nil
    local OnGetUpColorChanged = nil
    local OnBeastPowerColorChanged = nil
    local OnBeastPowerV2ColorChanged = nil
    local OnBeastSpawnColorChanged = nil
    local OnTimerTransparencyChanged = nil
    local OnIndicatorTransparencyChanged = nil
    local PickSetters = {}
    local PickPreviews = {}
    local SliderSetters = {}

    local PickSetters = {}
    local PickPreviews = {}
    local SliderSetters = {}
    local TranspUIs = {}

    local function CreatePickColor(parent, name, defaultColor, onChange, saveKey, order, defaultTransp, onTranspChange, transpKey)
        local h, s, v = defaultColor:ToHSV()
        local transp = defaultTransp or 0

        local holder = Instance.new("Frame")
        holder.Name = name .. "_Holder"
        holder.BackgroundTransparency = 1
        holder.Size = UDim2.new(1, 0, 0, 0)
        holder.AutomaticSize = Enum.AutomaticSize.Y
        holder.ClipsDescendants = false
        holder.ZIndex = 5
        holder.LayoutOrder = order or 1
        holder.Parent = parent

        local holderLayout = Instance.new("UIListLayout", holder)
        holderLayout.FillDirection = Enum.FillDirection.Vertical
        holderLayout.Padding = UDim.new(0, 6)
        holderLayout.SortOrder = Enum.SortOrder.LayoutOrder

        local row = Instance.new("Frame")
        row.BackgroundTransparency = 1
        row.Size = UDim2.new(1, 0, 0, 24)
        row.LayoutOrder = 1
        row.Parent = holder

        local label = Instance.new("TextLabel")
        label.BackgroundTransparency = 1
        label.Size = UDim2.new(1, -40, 1, 0)
        label.Font = Enum.Font.Gotham
        label.TextSize = 13
        label.TextColor3 = Color3.fromRGB(210, 210, 210)
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.Text = name
        label.Parent = row

        local preview = Instance.new("TextButton")
        preview.BackgroundColor3 = defaultColor
        preview.Size = UDim2.new(0, 26, 0, 22)
        preview.Position = UDim2.new(1, -26, 0, 3)
        preview.Text = ""
        preview.AutoButtonColor = false
        preview.ZIndex = 5
        preview.Parent = row
        Instance.new("UICorner", preview).CornerRadius = UDim.new(0, 6)
        local ps = Instance.new("UIStroke", preview)
        ps.Color = Color3.fromRGB(70, 70, 70)
        ps.Thickness = 1
        if saveKey then PickPreviews[saveKey] = preview end

        local picker = Instance.new("Frame")
        picker.BackgroundColor3 = Color3.fromRGB(28, 28, 28)
        picker.BackgroundTransparency = 0.1
        picker.Size = UDim2.new(1, 0, 0, 165)
        picker.Visible = false
        picker.LayoutOrder = 2
        picker.ZIndex = 5
        picker.Parent = holder
        Instance.new("UICorner", picker).CornerRadius = UDim.new(0, 10)
        local pks = Instance.new("UIStroke", picker)
        pks.Color = Color3.fromRGB(60, 60, 60)
        pks.Thickness = 1

        local svBox = Instance.new("ImageButton")
        svBox.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
        svBox.Position = UDim2.new(0, 10, 0, 10)
        svBox.Size = UDim2.new(1, -42, 0, 110)
        svBox.AutoButtonColor = false
        svBox.Parent = picker
        Instance.new("UICorner", svBox).CornerRadius = UDim.new(0, 6)

        local whiteOverlay = Instance.new("Frame")
        whiteOverlay.Name = "WhiteGradient"
        whiteOverlay.BackgroundColor3 = Color3.new(1, 1, 1)
        whiteOverlay.BorderSizePixel = 0
        whiteOverlay.Size = UDim2.new(1, 0, 1, 0)
        whiteOverlay.ZIndex = 7
        whiteOverlay.Active = false
        whiteOverlay.Parent = svBox
        Instance.new("UICorner", whiteOverlay).CornerRadius = UDim.new(0, 6)
        local satGrad = Instance.new("UIGradient")
        satGrad.Rotation = 0
        satGrad.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(1, 1, 1))
        satGrad.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1)})
        satGrad.Parent = whiteOverlay
        local valFrame = Instance.new("Frame")
        valFrame.Name = "BlackGradient"
        valFrame.BackgroundColor3 = Color3.new(0, 0, 0)
        valFrame.BorderSizePixel = 0
        valFrame.Size = UDim2.new(1, 0, 1, 0)
        valFrame.ZIndex = 8
        valFrame.Active = false
        valFrame.Parent = svBox
        Instance.new("UICorner", valFrame).CornerRadius = UDim.new(0, 6)
        local valGrad = Instance.new("UIGradient")
        valGrad.Rotation = 90
        valGrad.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0)})
        valGrad.Parent = valFrame

        local svCursor = Instance.new("Frame")
        svCursor.Size = UDim2.new(0, 14, 0, 14)
        svCursor.BackgroundTransparency = 1
        svCursor.Parent = svBox
        local svInner = Instance.new("Frame")
        svInner.Size = UDim2.new(1, -4, 1, -4)
        svInner.Position = UDim2.new(0, 2, 0, 2)
        svInner.BackgroundTransparency = 1
        svInner.Parent = svCursor
        Instance.new("UICorner", svInner).CornerRadius = UDim.new(1, 0)
        local svStroke = Instance.new("UIStroke", svInner)
        svStroke.Color = Color3.fromRGB(255, 255, 255)
        svStroke.Thickness = 2

        local hueBar = Instance.new("ImageButton")
        hueBar.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        hueBar.Position = UDim2.new(1, -22, 0, 10)
        hueBar.Size = UDim2.new(0, 12, 1, -58)
        hueBar.AutoButtonColor = false
        hueBar.Parent = picker
        Instance.new("UICorner", hueBar).CornerRadius = UDim.new(1, 0)
        local hueGrad = Instance.new("UIGradient")
        hueGrad.Rotation = 90
        hueGrad.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromHSV(0, 1, 1)),
            ColorSequenceKeypoint.new(0.16, Color3.fromHSV(0.16, 1, 1)),
            ColorSequenceKeypoint.new(0.33, Color3.fromHSV(0.33, 1, 1)),
            ColorSequenceKeypoint.new(0.5, Color3.fromHSV(0.5, 1, 1)),
            ColorSequenceKeypoint.new(0.66, Color3.fromHSV(0.66, 1, 1)),
            ColorSequenceKeypoint.new(0.83, Color3.fromHSV(0.83, 1, 1)),
            ColorSequenceKeypoint.new(1, Color3.fromHSV(1, 1, 1)),
        })
        hueGrad.Parent = hueBar

        local hueCursor = Instance.new("Frame")
        hueCursor.Name = "HueCursor"
        hueCursor.AnchorPoint = Vector2.new(0, 0.5)
        hueCursor.Size = UDim2.new(1, 6, 0, 6)
        hueCursor.Position = UDim2.new(0, -3, 0, 0)
        hueCursor.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        hueCursor.BorderSizePixel = 0
        hueCursor.ZIndex = 10
        hueCursor.Active = false
        hueCursor.Parent = hueBar
        Instance.new("UICorner", hueCursor).CornerRadius = UDim.new(0, 2)
        Instance.new("UIStroke", hueCursor).Color = Color3.fromRGB(0, 0, 0)

        local transpLabel = Instance.new("TextLabel")
        transpLabel.BackgroundTransparency = 1
        transpLabel.Position = UDim2.new(0, 10, 0, 128)
        transpLabel.Size = UDim2.new(1, -70, 0, 14)
        transpLabel.Font = Enum.Font.Gotham
        transpLabel.TextSize = 12
        transpLabel.TextColor3 = Color3.fromRGB(190, 190, 190)
        transpLabel.TextXAlignment = Enum.TextXAlignment.Left
        transpLabel.Text = "Transparency"
        transpLabel.Parent = picker

        local transpVal = Instance.new("TextLabel")
        transpVal.BackgroundTransparency = 1
        transpVal.Position = UDim2.new(1, -52, 0, 128)
        transpVal.Size = UDim2.new(0, 42, 0, 14)
        transpVal.Font = Enum.Font.Gotham
        transpVal.TextSize = 12
        transpVal.TextColor3 = Color3.fromRGB(190, 190, 190)
        transpVal.TextXAlignment = Enum.TextXAlignment.Right
        transpVal.Text = string.format("%.2f", transp)
        transpVal.Parent = picker

        local transpTrack = Instance.new("TextButton")
        transpTrack.BackgroundColor3 = Color3.fromRGB(70, 70, 70)
        transpTrack.Position = UDim2.new(0, 10, 0, 147)
        transpTrack.Size = UDim2.new(1, -20, 0, 4)
        transpTrack.Text = ""
        transpTrack.AutoButtonColor = false
        transpTrack.Parent = picker
        Instance.new("UICorner", transpTrack).CornerRadius = UDim.new(1, 0)

        local transpFill = Instance.new("Frame")
        transpFill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        transpFill.Size = UDim2.new(transp, 0, 1, 0)
        transpFill.BorderSizePixel = 0
        transpFill.Parent = transpTrack
        Instance.new("UICorner", transpFill).CornerRadius = UDim.new(1, 0)

local UserInputService = game:GetService("UserInputService")

local transpTrack = Instance.new("TextButton")
transpTrack.BackgroundColor3 = Color3.fromRGB(70, 70, 70)
transpTrack.Position = UDim2.new(0, 10, 0, 147)
transpTrack.Size = UDim2.new(1, -20, 0, 4)
transpTrack.Text = ""
transpTrack.AutoButtonColor = false
transpTrack.Parent = picker
Instance.new("UICorner", transpTrack).CornerRadius = UDim.new(1, 0)

local transpFill = Instance.new("Frame")
transpFill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
transpFill.Size = UDim2.new(transp, 0, 1, 0)
transpFill.BorderSizePixel = 0
transpFill.Parent = transpTrack
Instance.new("UICorner", transpFill).CornerRadius = UDim.new(1, 0)

if transpKey then
    TranspUIs[transpKey] = TranspUIs[transpKey] or {}
    table.insert(TranspUIs[transpKey], {fill = transpFill, val = transpVal})
end

local function updateVisual(fire, skipSave)
    local color = Color3.fromHSV(h, s, v)
    preview.BackgroundColor3 = color
    svBox.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
    svCursor.Position = UDim2.new(s, -7, 1 - v, -7)
    hueCursor.Position = UDim2.new(0, -4, math.clamp(h, 0.03, 0.97), 0)
    if fire ~= false and onChange then onChange(color, skipSave) end
end

local function setTranspVisual(val)
    for _, ui in ipairs(TranspUIs[transpKey] or {}) do
        ui.fill.Size = UDim2.new(val, 0, 1, 0)
        ui.val.Text = string.format("%.2f", val)
    end
end

local function setTransp(val, fire)
    transp = math.clamp(val, 0, 1)
    setTranspVisual(transp)
    if fire ~= false and onTranspChange then onTranspChange(transp) end
end

if saveKey then
    PickSetters[saveKey] = function(c)
        h, s, v = c:ToHSV()
        preview.BackgroundColor3 = c
        svBox.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
        svCursor.Position = UDim2.new(s, -7, 1 - v, -7)
        hueCursor.Position = UDim2.new(0, -4, math.clamp(h, 0.03, 0.97), 0)
        if onChange then onChange(c, true) end
    end
end
if transpKey then
    SliderSetters[transpKey] = function(val)
        setTranspVisual(val)
        if onTranspChange then onTranspChange(val, true) end
    end
end

local draggingSV = false
local draggingHue = false
local draggingTransp = false
local dragInputTransp = nil

local function updateSV(input)
    local pos = svBox.AbsolutePosition
    local size = svBox.AbsoluteSize
    s = math.clamp((input.Position.X - pos.X) / size.X, 0, 1)
    v = 1 - math.clamp((input.Position.Y - pos.Y) / size.Y, 0, 1)
    updateVisual()
    SaveColors()
end
local function updateHue(input)
    local pos = hueBar.AbsolutePosition
    local size = hueBar.AbsoluteSize
    h = math.clamp((input.Position.Y - pos.Y) / size.Y, 0, 1)
    updateVisual()
    SaveColors()
end
local function updateTransp(input)
    local pos = transpTrack.AbsolutePosition
    local size = transpTrack.AbsoluteSize
    if size.X <= 0 then return end
    local val = math.clamp((input.Position.X - pos.X) / size.X, 0, 1)
    setTransp(val)
    SaveColors()
end

svBox.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then draggingSV = true updateSV(input) end
end)
hueBar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then draggingHue = true updateHue(input) end
end)
transpTrack.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then draggingTransp = true dragInputTransp = input updateTransp(input) end
end)

UserInputService.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
        if draggingSV then updateSV(input) end
        if draggingHue then updateHue(input) end
        if draggingTransp and input == dragInputTransp then updateTransp(input) end
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        draggingSV = false draggingHue = false
        if input == dragInputTransp then draggingTransp = false dragInputTransp = nil end
    end
end)

preview.MouseButton1Click:Connect(function()
    picker.Visible = not picker.Visible
end)
updateVisual(false)
setTransp(transp, false)
end

local function CreateTransparencySlider(parent, name, defaultValue, onChange, saveKey, order)
    if saveKey then
        SliderSetters[saveKey] = function(v)
            if onChange then onChange(v, true) end
        end
    end
    return nil
end

local function CreateResetButton(parent, text, keys, transpKeys)
    local btn = Instance.new("TextButton")
    btn.Name = text
    btn.Size = UDim2.new(1, 0, 0, 20)
    btn.BackgroundTransparency = 1
    btn.Text = text
    btn.Font = Enum.Font.Gotham
    btn.TextSize = 13
    btn.TextColor3 = Color3.fromRGB(170, 170, 170)
    btn.TextXAlignment = Enum.TextXAlignment.Left
    btn.BorderSizePixel = 0
    btn.AutoButtonColor = false
    btn.ZIndex = 5
    btn.LayoutOrder = 99
    btn.Parent = parent
    btn.MouseButton1Click:Connect(function()
        for _, k in ipairs(keys) do
            local def = DEFAULT_COLORS[k]
            if PickSetters[k] then PickSetters[k](def) end
            if PickPreviews[k] then PickPreviews[k].BackgroundColor3 = def end
        end
        for _, k in ipairs(transpKeys or {}) do
            local def = DEFAULT_TRANSP[k] or 0
            if SliderSetters[k] then SliderSetters[k](def) end
        end
        task.wait()
        SaveColors()
        for _, k in ipairs(keys) do
            if PickPreviews[k] then PickPreviews[k].BackgroundColor3 = DEFAULT_COLORS[k] end
        end
    end)
    btn.MouseEnter:Connect(function() btn.TextColor3 = Color3.fromRGB(255, 255, 255) end)
    btn.MouseLeave:Connect(function() btn.TextColor3 = Color3.fromRGB(170, 170, 170) end)
    return btn
end

    CreatePickColor(contentTimerColors, "Computer Color", ComputerColor, function(c, skip) ComputerColor = c if OnComputerColorChanged then OnComputerColorChanged(c) end if not skip then SaveColors() end end, "ComputerColor", 1)
    CreatePickColor(contentTimerColors, "Exit Door Color", ExitColor, function(c, skip) ExitColor = c if OnExitColorChanged then OnExitColorChanged(c) end if not skip then SaveColors() end end, "ExitColor", 2)
    CreatePickColor(contentTimerColors, "Door Timer Color", DoorColor, function(c, skip) DoorColor = c if OnDoorColorChanged then OnDoorColorChanged(c) end if not skip then SaveColors() end end, "DoorColor", 3)
    CreatePickColor(contentTimerColors, "Life Timer Color", LifeColor, function(c, skip) LifeColor = c if OnLifeColorChanged then OnLifeColorChanged(c) end if not skip then SaveColors() end end, "LifeColor", 4)
    CreatePickColor(contentTimerColors, "Walkspeed Color", WalkspeedColor, function(c, skip) WalkspeedColor = c if OnWalkspeedColorChanged then OnWalkspeedColorChanged(c) end if not skip then SaveColors() end end, "WalkspeedColor", 5)
    CreateTransparencySlider(contentTimerColors, "Transparency", TimerTransparency, function(v, skip) TimerTransparency = v if OnTimerTransparencyChanged then OnTimerTransparencyChanged(v) end if not skip then SaveColors() end end, "TimerTransparency", 6)
    CreateResetButton(contentTimerColors, "Reset Timer Colors", {"ComputerColor", "ExitColor", "DoorColor", "LifeColor", "WalkspeedColor"}, {"TimerTransparency"})

    CreatePickColor(contentIndicatorColors, "GetUp Color", GetUpColor, function(c, skip) GetUpColor = c if OnGetUpColorChanged then OnGetUpColorChanged(c) end if not skip then SaveColors() end end, "GetUpColor", 1)
    CreatePickColor(contentIndicatorColors, "Beast Power Color", BeastPowerColor, function(c, skip) BeastPowerColor = c if OnBeastPowerColorChanged then OnBeastPowerColorChanged(c) end if not skip then SaveColors() end end, "BeastPowerColor", 2)
    CreatePickColor(contentIndicatorColors, "Beast Power V2 Color", BeastPowerV2Color, function(c, skip) BeastPowerV2Color = c if OnBeastPowerV2ColorChanged then OnBeastPowerV2ColorChanged(c) end if not skip then SaveColors() end end, "BeastPowerV2Color", 3)
    CreatePickColor(contentIndicatorColors, "Beast Spawn Color", BeastSpawnColor, function(c, skip) BeastSpawnColor = c if OnBeastSpawnColorChanged then OnBeastSpawnColorChanged(c) end if not skip then SaveColors() end end, "BeastSpawnColor", 4)
    CreateTransparencySlider(contentIndicatorColors, "Transparency", IndicatorTransparency, function(v, skip) IndicatorTransparency = v if OnIndicatorTransparencyChanged then OnIndicatorTransparencyChanged(v) end if not skip then SaveColors() end end, "IndicatorTransparency", 5)
    CreateResetButton(contentIndicatorColors, "Reset Indicators Colors", {"GetUpColor", "BeastPowerColor", "BeastPowerV2Color", "BeastSpawnColor"}, {"IndicatorTransparency"})

    do
        local enabled = false
        local comps = {}
        local P = game:GetService("Players")
        local RS = game:GetService("ReplicatedStorage")
        local W = workspace
        CreateToggle(content1P, "Computer Progress", false, function(v)
            enabled = v
            if not v then for _, d in pairs(comps) do if d.gui then d.gui:Destroy() end end comps = {} end
        end)
        local function make(pc)
            if comps[pc] then return end
            local g = Instance.new("BillboardGui")
            g.Name = "ComputerProgressGui"
            g.Size = UDim2.new(0, 120, 0, 18)
            g.StudsOffset = Vector3.new(0, 3.5, 0)
            g.AlwaysOnTop = true
            g.Parent = pc
            local txt = Instance.new("TextLabel", g)
            txt.Size = UDim2.new(1, 0, 0.5, 0)
            txt.BackgroundTransparency = 1
            txt.TextScaled = true
            txt.Font = Enum.Font.GothamBold
            txt.TextColor3 = Color3.new(1, 1, 1)
            txt.TextStrokeTransparency = 0.4
            txt.Text = "0%"
            txt.TextTransparency = TimerTransparency
            local bg = Instance.new("Frame", g)
            bg.Position = UDim2.new(0, 0, 0.55, 0)
            bg.Size = UDim2.new(1, 0, 0.35, 0)
            bg.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
            bg.BorderSizePixel = 0
            bg.BackgroundTransparency = TimerTransparency
            Instance.new("UICorner", bg).CornerRadius = UDim.new(1, 0)
            local bar = Instance.new("Frame", bg)
            bar.Size = UDim2.new(0, 0, 1, 0)
            bar.BorderSizePixel = 0
            bar.BackgroundColor3 = ComputerColor
            bar.BackgroundTransparency = TimerTransparency
            Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)
            comps[pc] = {gui = g, bar = bar, txt = txt, bg = bg, p = 0, d = false}
        end
        local function progress(pc)
            local m = 0
            for _, p in pairs(pc:GetChildren()) do
                if p:IsA("BasePart") and p.Name:find("ComputerTrigger") then
                    for _, t in pairs(p:GetTouchingParts()) do
                        local pl = P:GetPlayerFromCharacter(t.Parent)
                        local s = pl and pl:FindFirstChild("TempPlayerStatsModule")
                        local ap = s and s:FindFirstChild("ActionProgress")
                        local r = s and s:FindFirstChild("Ragdoll")
                        if ap and r and not r.Value then m = math.max(m, ap.Value) end
                    end
                end
            end
            return m
        end
        OnComputerColorChanged = function(c) for _, d in pairs(comps) do if d.bar and not d.d then d.bar.BackgroundColor3 = c end end end
        local _oldTimerTransp = OnTimerTransparencyChanged
        OnTimerTransparencyChanged = function(t)
            if _oldTimerTransp then _oldTimerTransp(t) end
            for _, d in pairs(comps) do
                if d.bar then d.bar.BackgroundTransparency = t end
                if d.bg then d.bg.BackgroundTransparency = t end
                if d.txt then d.txt.TextTransparency = t end
            end
        end
        RunService.Heartbeat:Connect(function()
            if not enabled then return end
            for pc, d in pairs(comps) do
                if not d.d then
                    d.p = math.max(d.p, progress(pc))
                    d.bar.Size = UDim2.new(d.p, 0, 1, 0)
                    if d.p >= 1 then d.d = true d.txt.Text = "COMPLETED" d.txt.TextColor3 = Color3.fromRGB(0, 255, 0) d.bar.BackgroundColor3 = Color3.fromRGB(0, 255, 0)
                    else d.txt.Text = string.format("%.1f%%", d.p * 100) end
                end
            end
        end)
        task.spawn(function()
            while true do
                if enabled then
                    local m = RS:FindFirstChild("CurrentMap") m = m and m.Value
                    local map = m and W:FindFirstChild(tostring(m))
                    if map then for _, o in pairs(map:GetChildren()) do if o.Name == "ComputerTable" and not comps[o] then make(o) end end end
                end
                task.wait(1)
            end
        end)
    end

do
    local Players = game:GetService("Players")
    local LP = Players.LocalPlayer
    local enabled = false
    local doors = {}
    local folder
    local connAdded
    local loopThread
    local function getProgress(plr)
        local stats = plr:FindFirstChild("TempPlayerStatsModule")
        if not stats then return 0 end
        local ap = stats:FindFirstChild("ActionProgress") or stats:FindFirstChild("DoorProgress")
        return ap and ap.Value or 0
    end
    local function addDoor(d)
        if doors[d] then return end
        local part = d.PrimaryPart or d:FindFirstChildWhichIsA("BasePart")
        if not part then return end
        local g = Instance.new("BillboardGui")
        g.Name = "ExitDoorTimer"
        g.Size = UDim2.new(0,140,0,40)
        g.StudsOffset = Vector3.new(0,5,0)
        g.AlwaysOnTop = true
        g.Adornee = part
        g.Parent = folder
        local t = Instance.new("TextLabel")
        t.Size = UDim2.new(1,0,0.6,0)
        t.BackgroundTransparency = 1
        t.Text = "EXIT"
        t.TextScaled = true
        t.Font = Enum.Font.GothamBold
        t.TextColor3 = Color3.new(1,1,1)
        t.TextStrokeTransparency = 0
        t.TextStrokeColor3 = Color3.new(0,0,0)
        t.TextTransparency = TimerTransparency
        t.Parent = g
        local bg = Instance.new("Frame")
        bg.Size = UDim2.new(0.8,0,0,6)
        bg.Position = UDim2.new(0.1,0,0.7,0)
        bg.BackgroundColor3 = Color3.fromRGB(20,20,20)
        bg.BorderSizePixel = 0
        bg.BackgroundTransparency = TimerTransparency
        bg.Parent = g
        local f = Instance.new("Frame")
        f.Size = UDim2.new(0,0,1,0)
        f.BackgroundColor3 = ExitColor
        f.BorderSizePixel = 0
        f.BackgroundTransparency = TimerTransparency
        f.Parent = bg
        doors[d] = {p = part, t = t, f = f, bg = bg, gui = g, frozen = false}
    end
    local function removeAll()
        if connAdded then connAdded:Disconnect() connAdded = nil end
        loopThread = nil
        if folder then folder:Destroy() folder = nil end
        table.clear(doors)
    end
    OnExitColorChanged = function(c) for _, data in pairs(doors) do if data.f and not data.frozen then data.f.BackgroundColor3 = c end if data.t and data.t.Text ~= "EXIT" and not data.frozen then data.t.TextColor3 = c end end end
    local _prevExitTransp = OnTimerTransparencyChanged
    local _oldExitHandler = OnTimerTransparencyChanged
    local prevTimerTranspHandler = OnTimerTransparencyChanged
    OnTimerTransparencyChanged = function(t)
        if prevTimerTranspHandler then prevTimerTranspHandler(t) end
        for _, data in pairs(doors) do
            if data.f then data.f.BackgroundTransparency = t end
            if data.bg then data.bg.BackgroundTransparency = t end
            if data.t then data.t.TextTransparency = t end
        end
    end
    CreateToggle(content1P, "Exit Door Timer", false, function(v)
        enabled = v
        if not v then removeAll() return end
        removeAll()
        folder = Instance.new("Folder")
        folder.Name = "ExitDoorUI"
        folder.Parent = LP:WaitForChild("PlayerGui")
        for _,o in ipairs(workspace:GetDescendants()) do if o:IsA("Model") and (o.Name == "ExitDoor" or o.Name == "Exit") then addDoor(o) end end
        connAdded = workspace.DescendantAdded:Connect(function(o)
            if enabled and o:IsA("Model") and (o.Name == "ExitDoor" or o.Name == "Exit") then task.wait(0.2) addDoor(o) end
        end)
        task.spawn(function()
            loopThread = true
            while enabled and loopThread do
                task.wait(0.1)
                for d,data in pairs(doors) do
                    if not d.Parent then if data.gui then data.gui:Destroy() end doors[d] = nil
                    else
                        local best = 0
                        local using = false
                        for _,plr in ipairs(Players:GetPlayers()) do
                            local char = plr.Character
                            local hrp = char and char:FindFirstChild("HumanoidRootPart")
                            if hrp and (hrp.Position - data.p.Position).Magnitude <= 12 then
                                local prog = getProgress(plr)
                                if prog > 0 then using = true best = math.max(best, prog) end
                            end
                        end
                        local prog = using and math.clamp(best,0,1) or 0
                        if prog >= 0.99 and not data.frozen then
                            data.frozen = true data.f.Size = UDim2.new(1,0,1,0) data.f.BackgroundColor3 = Color3.fromRGB(0, 255, 0) data.t.Text = "OPEN: 100%" data.t.TextColor3 = Color3.fromRGB(0, 255, 0)
                        elseif prog <= 0.01 and data.frozen then
                            data.frozen = false data.f.BackgroundColor3 = ExitColor data.f.Size = UDim2.new(0,0,1,0) data.t.Text = "EXIT" data.t.TextColor3 = Color3.new(1,1,1)
                        elseif not data.frozen then
                            data.f.Size = UDim2.new(prog,0,1,0) data.t.Text = (prog > 0.01) and ("OPENING: "..math.floor(prog*100).."%") or "EXIT" data.t.TextColor3 = (prog > 0) and ExitColor or Color3.new(1,1,1)
                        end
                    end
                end
            end
        end)
    end)
end

do
    local Players = game:GetService("Players")
    local RunService = game:GetService("RunService")
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local TweenService = game:GetService("TweenService")
    local map = ReplicatedStorage:WaitForChild("CurrentMap")
    local tick = tick
    local string_format = string.format
    local math_clamp = math.clamp
    local Instance_new = Instance.new
    local Vector3_new = Vector3.new
    local UDim2_new = UDim2.new
    local localPlayer = Players.LocalPlayer
    local enabled = false
    local lastUpdate = 0
    if getgenv().DoorTrackerConn then getgenv().DoorTrackerConn:Disconnect() getgenv().DoorTrackerConn = nil end
    if getgenv().DoorMapChangedConn then getgenv().DoorMapChangedConn:Disconnect() getgenv().DoorMapChangedConn = nil end
    if getgenv().DoorsList then for i = 1, #getgenv().DoorsList do local door = getgenv().DoorsList[i] if door and door.Parent then local b = door:FindFirstChild("BillboardGui") if b then b:Destroy() end end end end
    getgenv().DoorsList = {}
    getgenv().DoorProgressData = {}
    local backgroundColor = Color3.fromRGB(32, 32, 32)
    local progressTransparency = 0.1
    local backgroundTransparency = 0.4
    local displaySeconds = true
    local displayOpener = true
    OnDoorColorChanged = function(c)
        for door, _ in pairs(getgenv().DoorProgressData) do
            if door and door.Parent then
                local gui = door:FindFirstChild("BillboardGui")
                if gui then
                    local fill = gui:FindFirstChild("ProgressBox") and gui.ProgressBox:FindFirstChild("ProgressFill")
                    if fill then fill.BackgroundColor3 = c end
                    local pct = gui:FindFirstChild("PercentageBox")
                    if pct then pct.TextColor3 = c end
                    local nameL = gui:FindFirstChild("PlayerNameLabel")
                    if nameL then nameL.TextColor3 = c end
                end
            end
        end
    end
    local prevDoorTransp = OnTimerTransparencyChanged
    OnTimerTransparencyChanged = function(t)
        if prevDoorTransp then prevDoorTransp(t) end
        for door, _ in pairs(getgenv().DoorProgressData) do
            if door and door.Parent then
                local gui = door:FindFirstChild("BillboardGui")
                if gui then
                    local box = gui:FindFirstChild("ProgressBox")
                    if box then box.BackgroundTransparency = math.clamp(0.4 + t * 0.6, 0, 1) end
                    local fill = box and box:FindFirstChild("ProgressFill")
                    if fill then fill.BackgroundTransparency = math.clamp(0.1 + t * 0.8, 0, 1) end
                    local pct = gui:FindFirstChild("PercentageBox")
                    if pct then pct.TextTransparency = t end
                    local nameL = gui:FindFirstChild("PlayerNameLabel")
                    if nameL then nameL.TextTransparency = t end
                end
            end
        end
    end
    CreateToggle(content1P, "Door Timer", false, function(state)
        enabled = state
        if not state then
            if getgenv().DoorTrackerConn then getgenv().DoorTrackerConn:Disconnect() getgenv().DoorTrackerConn = nil end
            for door, _ in pairs(getgenv().DoorProgressData) do if door and door.Parent then local b = door:FindFirstChild("BillboardGui") if b then b:Destroy() end end end
            table.clear(getgenv().DoorsList)
            table.clear(getgenv().DoorProgressData)
        else setupDoors() startTracker() end
    end)
    local function getmap() return map.Value end
    local function getObjectPosition(object)
        if object:IsA("Model") then local primary = object.PrimaryPart if primary then return primary.Position end local cf = object:GetPivot() if cf then return cf.Position end
        elseif object:IsA("BasePart") then return object.Position end
        return Vector3_new(0, 0, 0)
    end
    local function findNearestObject(playerPosition, objectList)
        local nearestObject = nil
        local shortestDistance = math.huge
        for i = 1, #objectList do local object = objectList[i] if object.Parent then local distance = (playerPosition - getObjectPosition(object)).Magnitude if distance < shortestDistance then shortestDistance = distance nearestObject = object end end end
        return nearestObject, shortestDistance
    end
    local function isDoorLocked(door)
        local trigger = door:FindFirstChild("DoorTrigger")
        if trigger then local actionSign = trigger:FindFirstChild("ActionSign") if actionSign then return actionSign.Value ~= 11 end end
        return true
    end
    local function isValidDoor(obj)
        if obj:IsA("Script") or obj:IsA("LocalScript") or obj:IsA("ModuleScript") then return false end
        if not (obj:IsA("Model") or obj:IsA("BasePart")) then return false end
        return true
    end
    local function createUIForDoor(door)
        if door:FindFirstChild("BillboardGui") then door.BillboardGui:Destroy() end
        local BillboardGui = Instance_new("BillboardGui")
        BillboardGui.Name = "BillboardGui"
        BillboardGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        BillboardGui.Active = true
        BillboardGui.AlwaysOnTop = true
        BillboardGui.LightInfluence = 1
        BillboardGui.Size = UDim2_new(10, 0, 10, 0)
        BillboardGui.StudsOffset = Vector3_new(0, 0, 0)
        BillboardGui.Enabled = true
        BillboardGui.Parent = door
        local ProgressBox = Instance_new("TextLabel")
        ProgressBox.Name = "ProgressBox"
        ProgressBox.AnchorPoint = Vector2.new(0.5, 0)
        ProgressBox.BackgroundColor3 = backgroundColor
        ProgressBox.BackgroundTransparency = math.clamp(0.4 + TimerTransparency * 0.6, 0, 1)
        ProgressBox.BorderSizePixel = 0
        ProgressBox.Position = UDim2_new(0.5, 0, 0.6, 0)
        ProgressBox.Size = UDim2_new(0.7, 0, 0.08, 0)
        ProgressBox.SizeConstraint = Enum.SizeConstraint.RelativeYY
        ProgressBox.Text = ""
        ProgressBox.Parent = BillboardGui
        local ProgressFill = Instance_new("TextLabel")
        ProgressFill.Name = "ProgressFill"
        ProgressFill.BackgroundColor3 = DoorColor
        ProgressFill.BackgroundTransparency = math.clamp(0.1 + TimerTransparency * 0.8, 0, 1)
        ProgressFill.BorderSizePixel = 0
        ProgressFill.Size = UDim2_new(0, 0, 1, 0)
        ProgressFill.ZIndex = 2
        ProgressFill.Text = ""
        ProgressFill.Parent = ProgressBox
        local PercentageBox = Instance_new("TextLabel")
        PercentageBox.Name = "PercentageBox"
        PercentageBox.AnchorPoint = Vector2.new(0.5, 0)
        PercentageBox.BackgroundTransparency = 1
        PercentageBox.Position = UDim2_new(0.5, 0, 0.45, 0)
        PercentageBox.Size = UDim2_new(0.7, 0, 0.1, 0)
        PercentageBox.SizeConstraint = Enum.SizeConstraint.RelativeYY
        PercentageBox.Text = "0.0%"
        PercentageBox.TextColor3 = DoorColor
        PercentageBox.TextTransparency = TimerTransparency
        PercentageBox.TextScaled = true
        PercentageBox.Parent = BillboardGui
        local PlayerNameLabel = Instance_new("TextLabel")
        PlayerNameLabel.Name = "PlayerNameLabel"
        PlayerNameLabel.AnchorPoint = Vector2.new(0.5, 0)
        PlayerNameLabel.BackgroundTransparency = 1
        PlayerNameLabel.Position = UDim2_new(0.5, 0, 0.3, 0)
        PlayerNameLabel.Size = UDim2_new(0.7, 0, 0.12, 0)
        PlayerNameLabel.SizeConstraint = Enum.SizeConstraint.RelativeYY
        PlayerNameLabel.Text = ""
        PlayerNameLabel.TextColor3 = DoorColor
        PlayerNameLabel.TextTransparency = TimerTransparency
        PlayerNameLabel.TextScaled = true
        PlayerNameLabel.TextStrokeTransparency = 0.5
        PlayerNameLabel.Parent = BillboardGui
    end
    local function updateDoorUI(door, progress, timeRemaining)
        local gui = door:FindFirstChild("BillboardGui")
        if not gui then return end
        local ProgressBox = gui:FindFirstChild("ProgressBox")
        local ProgressFill = ProgressBox and ProgressBox:FindFirstChild("ProgressFill")
        local PercentageBox = gui:FindFirstChild("PercentageBox")
        local PlayerNameLabel = gui:FindFirstChild("PlayerNameLabel")
        if not ProgressBox or not ProgressFill or not PercentageBox then return end
        progress = math_clamp(progress or 0, 0, 1)
        local percentageText = string_format("%.1f%%", progress * 100)
        if displaySeconds and timeRemaining and timeRemaining > 0 then PercentageBox.Text = percentageText.. " | ".. string_format("%.1fs", timeRemaining) else PercentageBox.Text = percentageText end
        local data = getgenv().DoorProgressData[door]
        if PlayerNameLabel and data then PlayerNameLabel.Text = displayOpener and data.playerName ~= "" and data.playerName or "" end
        local targetSize = UDim2_new(progress, 0, 1, 0)
        if ProgressFill.Size ~= targetSize then TweenService:Create(ProgressFill, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = targetSize}):Play() end
    end
    local function checkDoorStates()
        for door, data in pairs(getgenv().DoorProgressData) do
            if door and door.Parent then
                local locked = isDoorLocked(door)
                if data.playerName == "" then
                    local newProgress = locked and 0 or 1
                    if data.progress ~= newProgress then data.progress = newProgress data.timeRemaining = nil updateDoorUI(door, newProgress, nil) end
                end
            end
        end
    end
    function setupDoors()
        getgenv().DoorsList = {}
        getgenv().DoorProgressData = {}
        local currentMap = getmap()
        if currentMap then for _, v in pairs(currentMap:GetDescendants()) do local name = v.Name:lower() if (name == "singledoor" or name == "doubledoor") and isValidDoor(v) then table.insert(getgenv().DoorsList, v) getgenv().DoorProgressData[v] = {progress = 0, playerName = "", lastProgress = 0, lastUpdateTime = tick(), timeRemaining = nil, tween = nil} createUIForDoor(v) updateDoorUI(v, 0, nil) end end end
    end
    function startTracker()
        if getgenv().DoorTrackerConn then return end
        getgenv().DoorTrackerConn = RunService.Heartbeat:Connect(function()
            if not enabled then return end
            if tick() - lastUpdate < 0.1 then return end
            lastUpdate = tick()
            local activeDoors = {}
            local players = Players:GetPlayers()
            for i = 1, #players do
                local plr = players[i]
                local character = plr.Character
                if character and character:FindFirstChild("HumanoidRootPart") then
                    local stats = plr:FindFirstChild("TempPlayerStatsModule")
                    if stats then
                        local progressVal = stats:FindFirstChild("ActionProgress")
                        local ragdollVal = stats:FindFirstChild("Ragdoll")
                        local progress = progressVal and progressVal.Value or 0
                        if progress > 0 and not (ragdollVal and ragdollVal.Value) then
                            local playerPosition = character.HumanoidRootPart.Position
                            local nearestDoor, doorDistance = findNearestObject(playerPosition, getgenv().DoorsList)
                            if nearestDoor and doorDistance < 8 then
                                local data = getgenv().DoorProgressData[nearestDoor]
                                if data then
                                    if progress > 0 and (data.progress < 1 or data.progress > 0) then
                                        local currentTime = tick()
                                        local deltaProgress = progress - data.lastProgress
                                        local timeSinceLastUpdate = currentTime - data.lastUpdateTime
                                        local timeRemaining = nil
                                        if deltaProgress > 0 and timeSinceLastUpdate > 0 then timeRemaining = (1 - progress) / (deltaProgress / timeSinceLastUpdate) else timeRemaining = (1 - progress) * 1.5 end
                                        data.progress = progress data.playerName = plr.Name data.timeRemaining = timeRemaining data.lastProgress = progress data.lastUpdateTime = currentTime
                                        updateDoorUI(nearestDoor, progress, timeRemaining)
                                        activeDoors[nearestDoor] = true
                                    end
                                end
                            end
                        end
                    end
                end
            end
            for door, data in pairs(getgenv().DoorProgressData) do
                if not activeDoors[door] then
                    if data.playerName ~= "" then data.playerName = "" updateDoorUI(door, data.progress, nil) end
                    if isDoorLocked(door) and data.progress > 0 and data.progress < 1 then data.progress = 0 data.timeRemaining = nil updateDoorUI(door, 0, nil)
                    elseif not isDoorLocked(door) then data.progress = 1 updateDoorUI(door, 1, nil) end
                end
            end
            checkDoorStates()
        end)
        if getgenv().DoorMapChangedConn then getgenv().DoorMapChangedConn:Disconnect() end
        getgenv().DoorMapChangedConn = map.Changed:Connect(function() task.wait(2) if enabled then setupDoors() end end)
    end
end

do
    local _G_Life = false
    local _G_LifeC = {}
    local LP = Players.LocalPlayer
    local function disconnectAll() for _, c in ipairs(_G_LifeC) do pcall(function() c:Disconnect() end) end table.clear(_G_LifeC) end
    local function clearAllTags()
        for _, p in ipairs(Players:GetPlayers()) do
            if p.Character then local head = p.Character:FindFirstChild("Head") or p.Character:FindFirstChild("HumanoidRootPart") if head then local tag = head:FindFirstChild("LifeTag") if tag then tag:Destroy() end end end
        end
    end
    local function beast(p) local s = p:FindFirstChild("TempPlayerStatsModule", true) local v = s and s:FindFirstChild("IsBeast") return v and v.Value end
    local function color(v)
        if v >= 400 then return LifeColor
        elseif v >= 200 then return LifeColor:Lerp(Color3.fromRGB(255,210,80), 0.5)
        else return Color3.fromRGB(255,80,80) end
    end
    OnLifeColorChanged = function(c)
        for _, p in ipairs(Players:GetPlayers()) do
            if p.Character then local head = p.Character:FindFirstChild("Head") or p.Character:FindFirstChild("HumanoidRootPart") if head then local tag = head:FindFirstChild("LifeTag") if tag then local t = tag:FindFirstChildOfClass("TextLabel") if t and t.Text ~= "000s" then t.TextColor3 = c end end end end
        end
    end
    local prevLifeTransp = OnTimerTransparencyChanged
    OnTimerTransparencyChanged = function(t)
        if prevLifeTransp then prevLifeTransp(t) end
        for _, p in ipairs(Players:GetPlayers()) do
            if p.Character then local head = p.Character:FindFirstChild("Head") or p.Character:FindFirstChild("HumanoidRootPart") if head then local tag = head:FindFirstChild("LifeTag") if tag then local txt = tag:FindFirstChildOfClass("TextLabel") if txt then txt.TextTransparency = t end end end end
        end
    end
    local function createTag(char, player)
        if not _G_Life or player == LP then return end
        local head = char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
        if not head or head:FindFirstChild("LifeTag") then return end
        local stats = player:FindFirstChild("TempPlayerStatsModule", true)
        local hp = stats and stats:FindFirstChild("Health")
        if not hp then return end
        local gui = Instance.new("BillboardGui")
        gui.Name = "LifeTag"
        gui.Size = UDim2.new(0, 60, 0, 20)
        gui.StudsOffset = Vector3.new(0, 3, 0)
        gui.AlwaysOnTop = true
        gui.Parent = head
        local text = Instance.new("TextLabel")
        text.Size = UDim2.new(1, 0, 1, 0)
        text.BackgroundTransparency = 1
        text.TextScaled = true
        text.Font = Enum.Font.Arcade
        text.TextStrokeTransparency = 0.4
        text.TextTransparency = TimerTransparency
        text.Parent = gui
        local smooth = 500
        local conn = RunService.RenderStepped:Connect(function(dt)
            if not _G_Life or not char.Parent then gui:Destroy() return end
            if beast(player) then text.Text = "000s" text.TextColor3 = Color3.fromRGB(255,0,0) smooth = 500 return end
            local target = math.floor(math.clamp(hp.Value, 0, 100) / 100 * 500)
            smooth += (target - smooth) * math.clamp(dt * 8, 0, 1)
            local v = math.floor(smooth + 0.5)
            text.Text = v.. "s"
            text.TextColor3 = color(v)
        end)
        table.insert(_G_LifeC, conn)
    end
    local function hookPlayer(p)
        table.insert(_G_LifeC, p.CharacterAdded:Connect(function(c) task.wait(0.3) if _G_Life then createTag(c, p) end end))
        if p.Character and _G_Life then createTag(p.Character, p) end
    end
    CreateToggle(content1P, "Life Timer", false, function(v)
        _G_Life = v
        disconnectAll()
        clearAllTags()
        if not v then return end
        for _, p in ipairs(Players:GetPlayers()) do hookPlayer(p) end
        table.insert(_G_LifeC, Players.PlayerAdded:Connect(hookPlayer))
        task.spawn(function()
            while _G_Life do
                task.wait(2)
                if not _G_Life then break end
                for _, p in ipairs(Players:GetPlayers()) do
                    if p ~= LP and p.Character then local head = p.Character:FindFirstChild("Head") or p.Character:FindFirstChild("HumanoidRootPart") if head and not head:FindFirstChild("LifeTag") then createTag(p.Character, p) end end
                end
            end
        end)
    end)
end

    do
        local walkEnabled = false
        local connections = {}
        local localPlayer = Players.LocalPlayer
        OnWalkspeedColorChanged = function(c)
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr.Character then local head = plr.Character:FindFirstChild("Head") if head then local tag = head:FindFirstChild("SpeedTag") if tag then local l = tag:FindFirstChildOfClass("TextLabel") if l then l.TextColor3 = c end end end end
            end
        end
        local prevWalkTransp = OnTimerTransparencyChanged
        OnTimerTransparencyChanged = function(t)
            if prevWalkTransp then prevWalkTransp(t) end
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr.Character then local head = plr.Character:FindFirstChild("Head") if head then local tag = head:FindFirstChild("SpeedTag") if tag then local l = tag:FindFirstChildOfClass("TextLabel") if l then l.TextTransparency = t end end end end
            end
        end
        CreateToggle(content1P, "Walkspeed", false, function(Value)
            walkEnabled = Value
            if not Value then
                for _, c in ipairs(connections) do pcall(function() c:Disconnect() end) end
                table.clear(connections)
                for _, plr in ipairs(Players:GetPlayers()) do local head = plr.Character and plr.Character:FindFirstChild("Head") if head then local tag = head:FindFirstChild("SpeedTag") if tag then tag:Destroy() end end end
                return
            end
            table.clear(connections)
            local function createSpeedTag(character)
                if not walkEnabled then return end
                local player = Players:GetPlayerFromCharacter(character)
                if player == localPlayer then return end
                local humanoid = character:FindFirstChildOfClass("Humanoid")
                local head = character:FindFirstChild("Head")
                if not humanoid or not head or head:FindFirstChild("SpeedTag") then return end
                local billboard = Instance.new("BillboardGui")
                billboard.Name = "SpeedTag"
                billboard.Size = UDim2.new(0, 50, 0, 25)
                billboard.StudsOffset = Vector3.new(0, 2, 0)
                billboard.AlwaysOnTop = true
                billboard.Adornee = head
                billboard.Parent = head
                local label = Instance.new("TextLabel")
                label.Size = UDim2.new(1, 0, 1, 0)
                label.BackgroundTransparency = 1
                label.TextColor3 = WalkspeedColor
                label.TextTransparency = TimerTransparency
                label.TextStrokeTransparency = 0.3
                label.TextScaled = true
                label.Font = Enum.Font.GothamBold
                label.Parent = billboard
                local conn
                conn = RunService.RenderStepped:Connect(function()
                    if not walkEnabled or not character.Parent or not humanoid then conn:Disconnect() billboard:Destroy() return end
                    local speed = humanoid.WalkSpeed
                    label.Text = humanoid.MoveDirection.Magnitude > 0 and tostring(math.floor(speed)) or "0"
                end)
                table.insert(connections, conn)
            end
            local function monitorPlayer(plr)
                local c1 = plr.CharacterAdded:Connect(function(char) task.wait(0.5) createSpeedTag(char) end)
                table.insert(connections, c1)
                if plr.Character then createSpeedTag(plr.Character) end
            end
            for _, plr in ipairs(Players:GetPlayers()) do monitorPlayer(plr) end
            local c2 = Players.PlayerAdded:Connect(monitorPlayer)
            table.insert(connections, c2)
            task.spawn(function()
                while walkEnabled do
                    task.wait(2)
                    for _, plr in ipairs(Players:GetPlayers()) do if plr.Character then createSpeedTag(plr.Character) end end
                end
            end)
        end)
    end

    do
        local Players = game:GetService("Players")
        local RunService = game:GetService("RunService")
        local LP = Players.LocalPlayer
        local E = { LP = LP, DURATION = 27.7, enabled = false, playerUI = {}, nameTags = {}, countdownTags = {}, uiOffset = 70, connections = {} }
        local function GetSmoothColor(timeLeft)
            local percent = math.clamp(timeLeft / E.DURATION, 0, 1)
            return GetUpColor:Lerp(Color3.fromRGB(255, 0, 0), 1 - percent)
        end
        OnGetUpColorChanged = function(c)
            for _, data in pairs(E.playerUI) do if data.timerLabel then data.timerLabel.TextColor3 = c end end
            for _, gui in pairs(E.countdownTags) do local l = gui:FindFirstChild("CountdownLabel") if l then l.TextColor3 = c end end
        end
        OnIndicatorTransparencyChanged = function(t)
            for _, data in pairs(E.playerUI) do if data.timerLabel then data.timerLabel.TextTransparency = t end end
            for _, gui in pairs(E.countdownTags) do local l = gui:FindFirstChild("CountdownLabel") if l then l.TextTransparency = t end end
        end
        local function createNameTag(player, head)
            if E.nameTags[player] then E.nameTags[player]:Destroy() end
            local billboardGui = Instance.new("BillboardGui")
            billboardGui.Name = "SurvivorNameTag"
            billboardGui.AlwaysOnTop = true
            billboardGui.Size = UDim2.new(4, 0, 1, 0)
            billboardGui.StudsOffset = Vector3.new(0, 4.5, 0)
            billboardGui.Parent = head
            local label = Instance.new("TextLabel")
            label.Name = "NameLabel"
            label.Size = UDim2.new(1, 0, 1, 0)
            label.BackgroundTransparency = 1
            label.TextScaled = true
            label.Font = Enum.Font.GothamBold
            label.TextColor3 = Color3.fromRGB(255, 255, 255)
            label.TextStrokeTransparency = 1
            label.Text = player.Name
            label.Parent = billboardGui
            local stroke = Instance.new("UIStroke", label)
            stroke.Color = Color3.fromRGB(0, 0, 0)
            stroke.Thickness = 2
            E.nameTags[player] = billboardGui
            return billboardGui
        end
        local function removeNameTag(player) if E.nameTags[player] then E.nameTags[player]:Destroy() E.nameTags[player] = nil end end
        local function createCountdownLabel(player, head)
            if E.countdownTags[player] then E.countdownTags[player]:Destroy() end
            local billboardGui = Instance.new("BillboardGui")
            billboardGui.Name = "RagdollCountdown"
            billboardGui.AlwaysOnTop = true
            billboardGui.Size = UDim2.new(3, 0, 1, 0)
            billboardGui.StudsOffset = Vector3.new(0, 3, 0)
            billboardGui.Parent = head
            local label = Instance.new("TextLabel")
            label.Name = "CountdownLabel"
            label.Size = UDim2.new(1, 0, 1, 0)
            label.BackgroundTransparency = 1
            label.TextScaled = true
            label.Font = Enum.Font.GothamBold
            label.TextColor3 = GetUpColor
            label.TextTransparency = IndicatorTransparency
            label.TextStrokeTransparency = 1
            label.Text = string.format("%.3f", E.DURATION)
            label.Parent = billboardGui
            local stroke = Instance.new("UIStroke", label)
            stroke.Color = Color3.fromRGB(0, 0, 0)
            stroke.Thickness = 2
            E.countdownTags[player] = billboardGui
            return billboardGui, label
        end
        local function removeCountdownLabel(player) if E.countdownTags[player] then E.countdownTags[player]:Destroy() E.countdownTags[player] = nil end end
        local function RepositionBottomUIs()
            local index = 0
            for _, data in pairs(E.playerUI) do if data.frame and data.frame.Parent then data.frame.Position = UDim2.new(1, -260, 1, -90 - (index * E.uiOffset)) index += 1 end end
        end
        local function removeBottomRightUI(player)
            if E.playerUI[player] then if E.playerUI[player].connection then E.playerUI[player].connection:Disconnect() end E.playerUI[player].screenGui:Destroy() E.playerUI[player] = nil RepositionBottomUIs() end
        end
        local function updateBottomRightUI(player, endTime)
            if player == E.LP then return end
            if E.playerUI[player] then return end
            local screenGui = Instance.new("ScreenGui")
            screenGui.Name = "RagdollUI_".. player.Name
            screenGui.ResetOnSpawn = false
            screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
            screenGui.Parent = E.LP:WaitForChild("PlayerGui")
            local frame = Instance.new("Frame")
            frame.Size = UDim2.new(0, 240, 0, 70)
            frame.BackgroundTransparency = 1
            frame.Parent = screenGui
            local nameLabel = Instance.new("TextLabel")
            nameLabel.Size = UDim2.new(1, 0, 0.4, 0)
            nameLabel.BackgroundTransparency = 1
            nameLabel.TextSize = 24
            nameLabel.Font = Enum.Font.GothamBold
            nameLabel.TextColor3 = Color3.fromRGB(255,255,255)
            nameLabel.TextStrokeTransparency = 1
            nameLabel.TextXAlignment = Enum.TextXAlignment.Right
            nameLabel.Text = player.Name
            nameLabel.Parent = frame
            local nameStroke = Instance.new("UIStroke", nameLabel)
            nameStroke.Color = Color3.fromRGB(0, 0, 0)
            nameStroke.Thickness = 2
            local timerLabel = Instance.new("TextLabel")
            timerLabel.Size = UDim2.new(1, 0, 0.6, 0)
            timerLabel.Position = UDim2.new(0, 0, 0.4, 0)
            timerLabel.BackgroundTransparency = 1
            timerLabel.TextSize = 36
            timerLabel.Font = Enum.Font.GothamBold
            timerLabel.TextColor3 = GetUpColor
            timerLabel.TextTransparency = IndicatorTransparency
            timerLabel.TextStrokeTransparency = 1
            timerLabel.TextXAlignment = Enum.TextXAlignment.Right
            timerLabel.Text = string.format("%.3f", E.DURATION)
            timerLabel.Parent = frame
            local timerStroke = Instance.new("UIStroke", timerLabel)
            timerStroke.Color = Color3.fromRGB(0, 0, 0)
            timerStroke.Thickness = 2.5
            local count = 0
            for _ in pairs(E.playerUI) do count += 1 end
            frame.Position = UDim2.new(1, -260, 1, -90 - (count * E.uiOffset))
            local renderSteppedConnection
            renderSteppedConnection = RunService.RenderStepped:Connect(function()
                if not E.enabled then removeBottomRightUI(player) return end
                local secondsLeft = endTime - tick()
                if secondsLeft < 0 or not player.Parent then removeBottomRightUI(player)
                else timerLabel.Text = string.format("%.3f", secondsLeft) timerLabel.TextColor3 = GetSmoothColor(secondsLeft) end
            end)
            E.playerUI[player] = {screenGui = screenGui, frame = frame, timerLabel = timerLabel, connection = renderSteppedConnection}
        end
        local function startRagdollCountdown(player, ragdoll)
            local character = player.Character or player.CharacterAdded:Wait()
            local head = character:FindFirstChild("Head")
            if not head then return end
            removeCountdownLabel(player)
            local _, label = createCountdownLabel(player, head)
            createNameTag(player, head)
            local endTime = tick() + E.DURATION
            local renderSteppedConnection
            renderSteppedConnection = RunService.RenderStepped:Connect(function()
                if not ragdoll.Value or not player.Parent or not E.enabled then removeCountdownLabel(player) removeNameTag(player) renderSteppedConnection:Disconnect() return end
                local secondsLeft = endTime - tick()
                if secondsLeft < 0 then removeCountdownLabel(player) removeNameTag(player) renderSteppedConnection:Disconnect()
                else label.Text = string.format("%.3f", secondsLeft) label.TextColor3 = GetSmoothColor(secondsLeft) end
            end)
            if E.LP ~= player then updateBottomRightUI(player, endTime) end
        end
        local function onRagdollChanged(player)
            local tempStats = player:WaitForChild("TempPlayerStatsModule")
            local ragdoll = tempStats:WaitForChild("Ragdoll")
            local conn = ragdoll.Changed:Connect(function()
                if not E.enabled then return end
                local character = player.Character or player.CharacterAdded:Wait()
                local head = character:FindFirstChild("Head")
                if not head then return end
                if ragdoll.Value then startRagdollCountdown(player, ragdoll)
                else removeBottomRightUI(player) removeNameTag(player) removeCountdownLabel(player) end
            end)
            table.insert(E.connections, conn)
            local charRemoving = player.CharacterRemoving:Connect(function() removeNameTag(player) removeCountdownLabel(player) removeBottomRightUI(player) end)
            table.insert(E.connections, charRemoving)
        end
        local function CleanupAll()
            for _, conn in ipairs(E.connections) do pcall(function() conn:Disconnect() end) end
            table.clear(E.connections)
            for player, _ in pairs(E.playerUI) do removeBottomRightUI(player) end
            for player, _ in pairs(E.nameTags) do removeNameTag(player) end
            for player, _ in pairs(E.countdownTags) do removeCountdownLabel(player) end
        end
        local function Init()
            for _, player in ipairs(Players:GetPlayers()) do if player.Character then onRagdollChanged(player) else player.CharacterAdded:Connect(function() onRagdollChanged(player) end) end end
            local added = Players.PlayerAdded:Connect(function(player) player.CharacterAdded:Connect(function() onRagdollChanged(player) end) end)
            table.insert(E.connections, added)
        end
        CreateToggle(content2P, "GetUp Timer", false, function(Value) E.enabled = Value if Value then Init() else CleanupAll() end end)
    end

    do
        local beastEnabled = false
        local loopThread = nil
        local CoreGui = game:GetService("CoreGui")
        local currentLabel = nil
        OnBeastPowerColorChanged = function(c) if currentLabel then currentLabel.TextColor3 = c end end
        local prevBeastTransp = OnIndicatorTransparencyChanged
        OnIndicatorTransparencyChanged = function(t)
            if prevBeastTransp then prevBeastTransp(t) end
            if currentLabel then currentLabel.TextTransparency = t currentLabel.BackgroundTransparency = math.clamp(0.35 + t * 0.5, 0, 1) end
        end
        CreateToggle(content2P, "Beast Power", false, function(Value)
            beastEnabled = Value
            if not Value then
                if loopThread then task.cancel(loopThread) loopThread = nil end
                local old = CoreGui:FindFirstChild("BeastPowerGui")
                if old then old:Destroy() end
                currentLabel = nil
                return
            end
            local old = CoreGui:FindFirstChild("BeastPowerGui")
            if old then old:Destroy() end
            local gui = Instance.new("ScreenGui")
            gui.Name = "BeastPowerGui"
            gui.ResetOnSpawn = false
            gui.Parent = CoreGui
            local label = Instance.new("TextLabel")
            label.Size = UDim2.new(0, 200, 0, 20)
            label.Position = UDim2.new(0.5, -100, 0.83, 0)
            label.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
            label.BackgroundTransparency = math.clamp(0.35 + IndicatorTransparency * 0.5, 0, 1)
            label.TextTransparency = IndicatorTransparency
            label.TextScaled = true
            label.Font = Enum.Font.GothamBold
            label.Text = ""
            label.TextColor3 = BeastPowerColor
            label.Parent = gui
            currentLabel = label
            local function getBeast()
                for _,p in ipairs(Players:GetPlayers()) do local char = p.Character local bp = char and char:FindFirstChild("BeastPowers") if bp then return bp end end
                return nil
            end
            loopThread = task.spawn(function()
                local readyShown = false
                while beastEnabled do
                    task.wait(0.2)
                    local bp = getBeast()
                    if not bp then gui.Enabled = false readyShown = false
                    else
                        gui.Enabled = true
                        local percent = bp:FindFirstChild("PowerProgressPercent")
                        if percent then
                            local value = math.floor(percent.Value * 100)
                            if value >= 100 then
                                if not readyShown then label.TextColor3 = Color3.fromRGB(0, 255, 0) label.Text = "BeastPower is Full" readyShown = true end
                            else
                                label.TextColor3 = BeastPowerColor
                                label.Text = "BeastPower Back In: ".. value.. "%"
                                readyShown = false
                            end
                        end
                    end
                end
            end)
        end)
    end

    do
        local _G_BeastPower2_Session = 0
        local _G_BeastPower2_Connections = {}
        local running = false
        local function disconnectAll() for _, c in ipairs(_G_BeastPower2_Connections) do pcall(function() c:Disconnect() end) end _G_BeastPower2_Connections = {} end
        local function clearAll()
            for _, plr in ipairs(Players:GetPlayers()) do local char = plr.Character local head = char and char:FindFirstChild("Head") if head then local g = head:FindFirstChild("RP") if g then g:Destroy() end end end
        end
        local function mkBBG(head)
            if head:FindFirstChild("RP") then return end
            local g = Instance.new("BillboardGui")
            g.Name = "RP"
            g.Size = UDim2.new(0, 80, 0, 20)
            g.StudsOffset = Vector3.new(0, 3, 0)
            g.AlwaysOnTop = true
            g.Parent = head
            local l = Instance.new("TextLabel")
            l.Size = UDim2.new(1, 0, 1, 0)
            l.BackgroundTransparency = 1
            l.TextColor3 = BeastPowerV2Color
            l.TextTransparency = IndicatorTransparency
            l.TextScaled = false
            l.TextSize = 11
            l.Font = Enum.Font.GothamBold
            l.Text = "0%"
            l.Parent = g
        end
        local function rmBBG(head) local g = head and head:FindFirstChild("RP") if g then g:Destroy() end end
        OnBeastPowerV2ColorChanged = function(c)
            for _, plr in ipairs(Players:GetPlayers()) do local char = plr.Character local head = char and char:FindFirstChild("Head") if head then local g = head:FindFirstChild("RP") if g then local l = g:FindFirstChildOfClass("TextLabel") if l and l.Text ~= "Full" then l.TextColor3 = c end end end end
        end
        local prevV2Transp = OnIndicatorTransparencyChanged
        OnIndicatorTransparencyChanged = function(t)
            if prevV2Transp then prevV2Transp(t) end
            for _, plr in ipairs(Players:GetPlayers()) do local char = plr.Character local head = char and char:FindFirstChild("Head") if head then local g = head:FindFirstChild("RP") if g then local l = g:FindFirstChildOfClass("TextLabel") if l then l.TextTransparency = t end end end end
        end
        local function setupCharacter(char)
            if not running then return end
            table.insert(_G_BeastPower2_Connections, char.ChildAdded:Connect(function(child) if child.Name == "BeastPowers" then local head = char:FindFirstChild("Head") if head then mkBBG(head) end end end))
            table.insert(_G_BeastPower2_Connections, char.ChildRemoved:Connect(function(child) if child.Name == "BeastPowers" then local head = char:FindFirstChild("Head") if head then rmBBG(head) end end end))
            table.insert(_G_BeastPower2_Connections, RunService.Heartbeat:Connect(function()
                if not running then return end
                local head = char:FindFirstChild("Head")
                local bp = char:FindFirstChild("BeastPowers")
                if not head then return end
                if not bp then rmBBG(head) return end
                local g = head:FindFirstChild("RP") or mkBBG(head)
                local v = bp:FindFirstChild("PowerProgressPercent")
                if g then
                    local label = g:FindFirstChildOfClass("TextLabel")
                    if label and v then
                        local value = math.clamp(v.Value * 100, 0, 100)
                        if value >= 100 then label.Text = "Full" label.TextColor3 = Color3.fromRGB(0, 255, 0)
                        else label.Text = tostring(math.floor(value)).. "%" label.TextColor3 = BeastPowerV2Color end
                    end
                end
            end))
        end
        CreateToggle(content2P, "Beast Power V2", false, function(Value)
            _G_BeastPower2_Session += 1
            disconnectAll()
            clearAll()
            running = Value
            if not Value then return end
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr.Character then setupCharacter(plr.Character) end
                table.insert(_G_BeastPower2_Connections, plr.CharacterAdded:Connect(function(char) task.wait(1) setupCharacter(char) end))
            end
            table.insert(_G_BeastPower2_Connections, Players.PlayerAdded:Connect(function(plr) table.insert(_G_BeastPower2_Connections, plr.CharacterAdded:Connect(function(char) task.wait(1) setupCharacter(char) end)) end))
        end)
    end

    do
        local CoreGui = game:GetService("CoreGui")
        local LP = Players.LocalPlayer
        local _G_BTC = nil
        local _G_BCC = nil
        local currentSpawnLabel = nil
        OnBeastSpawnColorChanged = function(c) if currentSpawnLabel then currentSpawnLabel.TextColor3 = c end end
        local prevSpawnTransp = OnIndicatorTransparencyChanged
        OnIndicatorTransparencyChanged = function(t)
            if prevSpawnTransp then prevSpawnTransp(t) end
            if currentSpawnLabel then currentSpawnLabel.TextTransparency = t end
        end
        local function disconnectAll() if _G_BTC then pcall(function() _G_BTC:Disconnect() end) end if _G_BCC then pcall(function() _G_BCC:Disconnect() end) end end
        CreateToggle(content2P, "Beast Spawn Timer", false, function(v)
            disconnectAll()
            local old = CoreGui:FindFirstChild("BeastTimerGui")
            if old then old:Destroy() end
            currentSpawnLabel = nil
            if not v then return end
            local gui = Instance.new("ScreenGui")
            gui.Name = "BeastTimerGui"
            gui.DisplayOrder = 999
            gui.Parent = CoreGui
            local label = Instance.new("TextLabel")
            label.AnchorPoint = Vector2.new(0.5, 0.5)
            label.Position = UDim2.new(0.5, 0, 0.5, 0)
            label.Size = UDim2.new(0, 320, 0, 70)
            label.BackgroundTransparency = 1
            label.TextSize = 34
            label.Font = Enum.Font.SpecialElite
            label.TextStrokeTransparency = 0.2
            label.TextStrokeColor3 = Color3.fromRGB(120, 0, 0)
            label.Text = ""
            label.TextColor3 = BeastSpawnColor
            label.TextTransparency = IndicatorTransparency
            label.Visible = false
            label.Parent = gui
            currentSpawnLabel = label
            local function drip(text, color)
                for i = 1, math.random(2, 4) do
                    local d = label:Clone()
                    d.Parent = gui
                    d.Text = text
                    d.TextColor3 = color
                    d.Position = label.Position + UDim2.new(0, math.random(-6, 6), 0, 0)
                    game:GetService("TweenService"):Create(d, TweenInfo.new(0.8), { Position = d.Position + UDim2.new(0, 0, 0, math.random(35, 60)), TextTransparency = 1 }):Play()
                    game:GetService("Debris"):AddItem(d, 1)
                end
            end
            local lastPos = nil
            local active = false
            local timeLeft = 0
            local TELEPORT = 20
            local DURATION = 16
            local function isBeast()
                local stats = LP:FindFirstChild("TempPlayerStatsModule")
                if not stats then return false end
                local ok, mod = pcall(require, stats)
                return ok and mod and mod.IsBeast
            end
            _G_BTC = RunService.Heartbeat:Connect(function(dt)
                local char = LP.Character
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                if not hrp then return end
                if isBeast() then label.Visible = false active = false return end
                if lastPos and not active and (hrp.Position - lastPos).Magnitude > TELEPORT then active = true timeLeft = DURATION label.Visible = true end
                lastPos = hrp.Position
                if active then
                    timeLeft -= dt
                    if timeLeft <= 0 then
                        active = false
                        label.Text = "The Beast is here..."
                        label.TextSize = 28
                        label.TextColor3 = Color3.fromRGB(255, 255, 255)
                        label.Visible = true
                        game:GetService("TweenService"):Create(label, TweenInfo.new(1), {TextTransparency = 0}):Play()
                        task.spawn(function() for i = 1, 25 do drip(label.Text, Color3.fromRGB(180, 0, 0)) task.wait(0.1) end end)
                        task.delay(3.5, function() if not active then label.Visible = false end end)
                    else
                        local color = timeLeft <= 5 and Color3.fromRGB(255, 60, 60) or BeastSpawnColor
                        label.TextColor3 = color
                        label.Text = string.format("%.2f", timeLeft)
                        if timeLeft <= 5 and math.random() < 0.6 then drip(label.Text, color) end
                    end
                end
            end)
            _G_BCC = LP.CharacterAdded:Connect(function() active = false lastPos = nil label.Visible = false end)
        end)
    end
end

do
    local settingsPageH = pages["Textures"]
    local L = game:GetService("Lighting")
    local R = game:GetService("RunService")
    local TweenService = game:GetService("TweenService")
    local UserInputService = game:GetService("UserInputService")
    local Players = game:GetService("Players")
    local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

    for _,v in pairs(settingsPageH:GetChildren()) do
        if v:IsA("Frame") then v:Destroy() end
    end

    local columnsH = Instance.new("Frame", settingsPageH)
    columnsH.Name = "Columns"
    columnsH.Size = UDim2.new(1, 0, 0, 0)
    columnsH.AutomaticSize = Enum.AutomaticSize.Y
    columnsH.BackgroundTransparency = 1
    Instance.new("UIPadding", columnsH).PaddingTop = UDim.new(0, 10)

    local leftColH = Instance.new("Frame", columnsH)
    leftColH.Name = "LeftCol"
    leftColH.Size = UDim2.new(0.5, -5, 0, 0)
    leftColH.AutomaticSize = Enum.AutomaticSize.Y
    leftColH.BackgroundTransparency = 1
    Instance.new("UIListLayout", leftColH).Padding = UDim.new(0, 10)

    local rightColH = Instance.new("Frame", columnsH)
    rightColH.Name = "RightCol"
    rightColH.Size = UDim2.new(0.5, -5, 0, 0)
    rightColH.Position = UDim2.new(0.5, 5, 0, 0)
    rightColH.AutomaticSize = Enum.AutomaticSize.Y
    rightColH.BackgroundTransparency = 1
    Instance.new("UIListLayout", rightColH).Padding = UDim.new(0, 10)

    local function CreateGroupbox(parent, title)
        local groupbox = Instance.new("Frame")
        groupbox.Size = UDim2.new(1, 0, 0, 0)
        groupbox.AutomaticSize = Enum.AutomaticSize.Y
        groupbox.BackgroundColor3 = Color3.fromRGB(0, 0, 00)
        groupbox.BackgroundTransparency = 0.7
        groupbox.Parent = parent
        Instance.new("UICorner", groupbox).CornerRadius = UDim.new(0, 8)

        local groupboxStroke = Instance.new("UIStroke", groupbox)
        groupboxStroke.Color = Color3.fromRGB(0, 0, 0)
        groupboxStroke.Thickness = 1
        groupboxStroke.Transparency = 0.2

        local header = Instance.new("Frame", groupbox)
        header.Size = UDim2.new(1, 0, 0, 35)
        header.BackgroundTransparency = 1

        local titleLabel = Instance.new("TextLabel", header)
        titleLabel.Size = UDim2.new(1, -30, 1, 0)
        titleLabel.Position = UDim2.new(0, 22, 0, 0)
        titleLabel.BackgroundTransparency = 1
        titleLabel.Text = title
        titleLabel.Font = Enum.Font.GothamBold
        titleLabel.TextSize = 13
        titleLabel.TextColor3 = Color3.fromRGB(220, 220, 220)
        titleLabel.TextXAlignment = Enum.TextXAlignment.Left

        local divider = Instance.new("Frame", groupbox)
        divider.Size = UDim2.new(1, -24, 0, 1)
        divider.Position = UDim2.new(0, 12, 0, 35)
        divider.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
        divider.BackgroundTransparency = 0.3
        divider.BorderSizePixel = 0

        local contentFrame = Instance.new("Frame", groupbox)
        contentFrame.Size = UDim2.new(1, -24, 0, 0)
        contentFrame.Position = UDim2.new(0, 12, 0, 45)
        contentFrame.BackgroundTransparency = 1
        contentFrame.AutomaticSize = Enum.AutomaticSize.Y
        Instance.new("UIListLayout", contentFrame).Padding = UDim.new(0, 8)
        Instance.new("UIPadding", contentFrame).PaddingBottom = UDim.new(0, 12)

        return groupbox, contentFrame
    end

    local function CreateToggle(parent, text, default, callback)
        local toggleFrame = Instance.new("Frame", parent)
        toggleFrame.Size = UDim2.new(1, 0, 0, 22)
        toggleFrame.BackgroundTransparency = 1

        local label = Instance.new("TextLabel", toggleFrame)
        label.Size = UDim2.new(1, -50, 1, 0)
        label.BackgroundTransparency = 1
        label.Text = text
        label.Font = Enum.Font.GothamBold
        label.TextSize = 13
        label.TextColor3 = Color3.fromRGB(180, 180, 180)
        label.TextXAlignment = Enum.TextXAlignment.Left

        local toggle = Instance.new("TextButton", toggleFrame)
        toggle.Size = UDim2.new(0, 40, 0, 18)
        toggle.Position = UDim2.new(1, -40, 0.5, -9)
        toggle.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        toggle.BackgroundTransparency = default and 0 or 1
        toggle.Text = ""
        toggle.AutoButtonColor = false
        Instance.new("UICorner", toggle).CornerRadius = UDim.new(1, 0)

        local stroke = Instance.new("UIStroke", toggle)
        stroke.Color = Color3.fromRGB(255, 255, 255)
        stroke.Thickness = 1.5
        stroke.Transparency = 0

        local circle = Instance.new("Frame", toggle)
        circle.Size = UDim2.new(0, 14, 0, 14)
        circle.Position = default and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7)
        circle.BackgroundColor3 = default and Color3.fromRGB(0, 0, 0) or Color3.fromRGB(255, 255, 255)
        circle.BorderSizePixel = 0
        Instance.new("UICorner", circle).CornerRadius = UDim.new(1, 0)

        local enabled = default
        toggle.MouseButton1Click:Connect(function()
            enabled = not enabled
            TweenService:Create(circle, TweenInfo.new(0.15, Enum.EasingStyle.Quad), {
                Position = enabled and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7),
                BackgroundColor3 = enabled and Color3.fromRGB(0, 0, 0) or Color3.fromRGB(255, 255, 255)
            }):Play()
            TweenService:Create(toggle, TweenInfo.new(0.15, Enum.EasingStyle.Quad), {
                BackgroundTransparency = enabled and 0 or 1
            }):Play()
            TweenService:Create(stroke, TweenInfo.new(0.15), {
                Color = Color3.fromRGB(255, 255, 255)
            }):Play()
            if callback then callback(enabled) end
        end)
        return toggleFrame
    end

    do
        local boxTextures, contentTextures = CreateGroupbox(leftColH, "Map Textures")
        boxTextures.BackgroundTransparency = 1
        boxTextures.BorderSizePixel = 0
        boxTextures.Size = UDim2.new(1,0,0)
        boxTextures.AutomaticSize = Enum.AutomaticSize.Y
        Instance.new("UICorner", boxTextures).CornerRadius = UDim.new(0,8)
        Instance.new("UIStroke", boxTextures).Color = Color3.fromRGB(70,70,70)
        Instance.new("UIListLayout", contentTextures).Padding = UDim.new(0, 8)

        do
            local originalParts = {}
            local function salvarOriginal()
                for _, part in ipairs(workspace:GetDescendants()) do
                    if part:IsA("BasePart") and not originalParts[part] then
                        originalParts[part] = {Material = part.Material, Color = part.Color}
                    end
                end
            end
            local function aplicarTijolos()
                salvarOriginal()
                for _, part in ipairs(workspace:GetDescendants()) do
                    if part:IsA("BasePart") then
                        part.Material = Enum.Material.Brick
                        part.Color = Color3.fromRGB(255,255,255)
                    end
                end
            end
            local function restaurarTijolos()
                for part, data in pairs(originalParts) do
                    if part and part.Parent then
                        part.Material = data.Material
                        part.Color = data.Color
                    end
                end
                table.clear(originalParts)
            end
            CreateToggle(contentTextures, "White Bricks", false, function(enabled)
                if enabled then aplicarTijolos() else restaurarTijolos() end
            end)
        end

        do
            local originalPartsSnow = {}
            local IgnoreNames = {ComputerTable = true, ExitDoor = true}
            local function salvarOriginalSnow()
                for _, part in ipairs(workspace:GetDescendants()) do
                    if part:IsA("BasePart") and part.Anchored and not IgnoreNames[part.Name] and not originalPartsSnow[part] then
                        originalPartsSnow[part] = {Material = part.Material, Color = part.Color}
                    end
                end
            end
            local function aplicarSnow()
                salvarOriginalSnow()
                for _, part in ipairs(workspace:GetDescendants()) do
                    if part:IsA("BasePart") and part.Anchored and not IgnoreNames[part.Name] then
                        part.Material = Enum.Material.Snow
                        part.Color = Color3.fromRGB(255, 255, 255)
                    end
                end
            end
            local function restaurarSnow()
                for part, data in pairs(originalPartsSnow) do
                    if part and part.Parent then
                        part.Material = data.Material
                        part.Color = data.Color
                    end
                end
                table.clear(originalPartsSnow)
            end
            CreateToggle(contentTextures, "Snow Map", false, function(enabled)
                if enabled then aplicarSnow() else restaurarSnow() end
            end)
        end

        do
            local originalPartsRemove = {}
            local removedInstances = {}
            local function salvarOriginalRemove()
                for _, part in ipairs(workspace:GetDescendants()) do
                    if part:IsA("BasePart") and not originalPartsRemove[part] then
                        originalPartsRemove[part] = {Material = part.Material, Reflectance = part.Reflectance}
                    end
                end
            end
            local function aplicarRemoveTexture()
                salvarOriginalRemove()
                for _, item in pairs(workspace:GetDescendants()) do
                    if item:IsA("Texture") or item:IsA("Decal") then
                        pcall(function()
                            item:SetAttribute("OriginalParent", item.Parent)
                            item.Parent = nil
                            table.insert(removedInstances, item)
                        end)
                    elseif item:IsA("BasePart") then
                        pcall(function()
                            item.Reflectance = 0
                            item.Material = Enum.Material.SmoothPlastic
                        end)
                    end
                end
            end
            local function restaurarRemoveTexture()
                for part, data in pairs(originalPartsRemove) do
                    if part and part.Parent then
                        part.Material = data.Material
                        part.Reflectance = data.Reflectance
                    end
                end
                for _, instance in pairs(removedInstances) do
                    pcall(function()
                        instance.Parent = instance:GetAttribute("OriginalParent")
                    end)
                end
                table.clear(originalPartsRemove)
                table.clear(removedInstances)
            end
            CreateToggle(contentTextures, "Remove Textures", false, function(enabled)
                if enabled then aplicarRemoveTexture() else restaurarRemoveTexture() end
            end)
        end

        do
            local faces = {"Front", "Back", "Bottom", "Top", "Right", "Left"}
            local materials = {
                Wood = "3258599312", WoodPlanks = "8676581022",
                Brick = "8558400252", Cobblestone = "5003953441",
                Concrete = "7341687607", DiamondPlate = "6849247561",
                Fabric = "118776397", Granite = "4722586771",
                Grass = "4722588177", Ice = "3823766459",
                Marble = "62967586", Metal = "62967586",
                Sand = "152572215"
            }
            local tamanhoDoBloco = 4
            local originalData = {}
            local minecraftConnection
            local function processPart(part)
                if part:IsA("BasePart") then
                    local textureId = materials[part.Material.Name]
                    if textureId then
                        if not originalData[part] then
                            originalData[part] = {Material = part.Material}
                        end
                        for _, face in ipairs(faces) do
                            local newTexture = Instance.new("Texture")
                            newTexture.Name = "MinecraftTexture"
                            newTexture.Texture = "rbxassetid://".. textureId
                            newTexture.Face = Enum.NormalId[face]
                            newTexture.StudsPerTileU = tamanhoDoBloco
                            newTexture.StudsPerTileV = tamanhoDoBloco
                            newTexture.Color3 = part.Color
                            newTexture.Transparency = part.Transparency
                            newTexture.Parent = part
                        end
                        part.Material = Enum.Material.SmoothPlastic
                    end
                end
            end
            local function restoreParts()
                for part, data in pairs(originalData) do
                    if part and part.Parent then
                        part.Material = data.Material
                        for _, obj in ipairs(part:GetChildren()) do
                            if obj:IsA("Texture") and obj.Name == "MinecraftTexture" then
                                obj:Destroy()
                            end
                        end
                    end
                end
                originalData = {}
            end
            CreateToggle(contentTextures, "Minecraft Texture", false, function(enabled)
                if enabled then
                    for _, obj in ipairs(workspace:GetDescendants()) do processPart(obj) end
                    minecraftConnection = workspace.DescendantAdded:Connect(function(newObj)
                        task.defer(function() processPart(newObj) end)
                    end)
                else
                    if minecraftConnection then minecraftConnection:Disconnect() minecraftConnection = nil end
                    restoreParts()
                end
            end)
        end
    end

    local boxTexture, contentTexture = CreateGroupbox(leftColH, "Double Jump Effect")
    boxTexture.BackgroundColor3 = Color3.fromRGB(0,0,0)
    boxTexture.BackgroundTransparency = 1
    boxTexture.BorderSizePixel = 0
    boxTexture.Size = UDim2.new(1,0,0,300)
    Instance.new("UICorner", boxTexture).CornerRadius = UDim.new(0,8)
    Instance.new("UIStroke", boxTexture).Color = Color3.fromRGB(70,70,70)

    local currentTexture, connection

    local function save(v)
        if not v:GetAttribute("OldTexture") then
            v:SetAttribute("OldTexture", v.Texture)
        end
    end

    local function applyAll()
        for _, v in ipairs(workspace:GetDescendants()) do
            if v:IsA("ParticleEmitter") or v:IsA("Trail") or v:IsA("Beam") then
                save(v)
                if currentTexture then v.Texture = currentTexture end
            end
        end
    end

    local function start()
        if connection then connection:Disconnect() end
        connection = workspace.DescendantAdded:Connect(function(v)
            if v:IsA("ParticleEmitter") or v:IsA("Trail") or v:IsA("Beam") then
                save(v)
                if currentTexture then v.Texture = currentTexture end
            end
        end)
    end

    local function restoreAll()
        if connection then connection:Disconnect() connection = nil end
        for _, v in ipairs(workspace:GetDescendants()) do
            if v:IsA("ParticleEmitter") or v:IsA("Trail") or v:IsA("Beam") then
                local old = v:GetAttribute("OldTexture")
                if old then v.Texture = old end
            end
        end
        currentTexture = nil
    end

    local inputHolder = Instance.new("Frame", contentTexture)
    inputHolder.Size = UDim2.new(1,0,0,28)
    inputHolder.BackgroundTransparency = 1

    local inputBox = Instance.new("TextBox", inputHolder)
    inputBox.Size = UDim2.new(1,-70,1,0)
    inputBox.BackgroundColor3 = Color3.fromRGB(0,0,0)
    inputBox.BackgroundTransparency = 0.35
    inputBox.PlaceholderText = "Enter Texture ID..."
    inputBox.Text = ""
    inputBox.Font = Enum.Font.Gotham
    inputBox.TextSize = 12
    inputBox.TextColor3 = Color3.fromRGB(235,235,235)
    inputBox.BorderSizePixel = 0
    inputBox.ClearTextOnFocus = false
    Instance.new("UICorner", inputBox).CornerRadius = UDim.new(0,6)

    local applyBtn = Instance.new("TextButton", inputHolder)
    applyBtn.Size = UDim2.new(0,65,1,0)
    applyBtn.Position = UDim2.new(1,-65,0,0)
    applyBtn.BackgroundColor3 = Color3.fromRGB(0,0,0)
    applyBtn.BackgroundTransparency = 0
    applyBtn.Text = "Apply"
    applyBtn.Font = Enum.Font.GothamBold
    applyBtn.TextSize = 12
    applyBtn.TextColor3 = Color3.fromRGB(235,235,235)
    applyBtn.BorderSizePixel = 0
    Instance.new("UICorner", applyBtn).CornerRadius = UDim.new(0,6)

    applyBtn.MouseButton1Click:Connect(function()
        local id = inputBox.Text
        if id ~= "" then
            if not string.find(id, "rbxassetid://") then
                id = "rbxassetid://"..id
            end
            currentTexture = id
            applyAll()
            start()
        end
    end)

    local scrollFrame = Instance.new("ScrollingFrame", contentTexture)
    scrollFrame.Size = UDim2.new(1,0,1,-34)
    scrollFrame.Position = UDim2.new(0,0,0,34)
    scrollFrame.BackgroundTransparency = 1
    scrollFrame.ScrollBarThickness = 4
    scrollFrame.CanvasSize = UDim2.new(0,0,0,0)
    scrollFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scrollFrame.BorderSizePixel = 0

    local gridLayout = Instance.new("UIGridLayout", scrollFrame)
    gridLayout.CellSize = UDim2.new(0,50,0,50)
    gridLayout.CellPadding = UDim2.new(0,6,0,6)
    gridLayout.SortOrder = Enum.SortOrder.LayoutOrder

    local function createTextureButton(name, id, image)
        local btn = Instance.new("ImageButton", scrollFrame)
        btn.BackgroundColor3 = Color3.fromRGB(0,0,0)
        btn.BackgroundTransparency = 0.35
        btn.BorderSizePixel = 0
        btn.Image = image or ""
        btn.LayoutOrder = name == "Default" and 0 or 1
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0,6)

        if name == "Default" then
            local textLabel = Instance.new("TextLabel", btn)
            textLabel.Size = UDim2.new(1,0,1,0)
            textLabel.BackgroundTransparency = 1
            textLabel.Text = "Default"
            textLabel.Font = Enum.Font.GothamBold
            textLabel.TextSize = 11
            textLabel.TextColor3 = Color3.fromRGB(235,235,235)
        end

        btn.MouseButton1Click:Connect(function()
            if name == "Default" then
                restoreAll()
            else
                currentTexture = id
                applyAll()
                start()
            end
            for _,v in pairs(scrollFrame:GetChildren()) do
                if v:IsA("ImageButton") then
                    TweenService:Create(v,TweenInfo.new(0.15),{BackgroundColor3 = Color3.fromRGB(35,35,35)}):Play()
                end
            end
            TweenService:Create(btn,TweenInfo.new(0.15),{BackgroundColor3 = Color3.fromRGB(65,65,65)}):Play()
        end)
    end

    local textures = {
        {"Default", nil, ""},
        {"Effect 1", "rbxassetid://81110491136307", "rbxassetid://81110491136307"},
        {"Effect 2", "rbxassetid://117864251880006", "rbxassetid://117864251880006"},
        {"Effect 3", "rbxassetid://120181545812734", "rbxassetid://120181545812734"},
        {"Effect 4", "rbxassetid://74056211768119", "rbxassetid://74056211768119"},
        {"Effect 5", "rbxassetid://116419901031627", "rbxassetid://116419901031627"},
        {"Effect 6", "rbxassetid://92247449256845", "rbxassetid://92247449256845"},
        {"Effect 7", "rbxassetid://113423466689563", "rbxassetid://113423466689563"},
        {"Effect 8", "rbxassetid://90279999098357", "rbxassetid://90279999098357"},
        {"Effect 9", "rbxassetid://94123299347751", "rbxassetid://94123299347751"},
        {"Effect 10", "rbxassetid://105065705443269", "rbxassetid://105065705443269"},
        {"Effect 11", "rbxassetid://122902019815288", "rbxassetid://122902019815288"},
        {"Effect 12", "rbxassetid://138617722401997", "rbxassetid://138617722401997"},
        {"Effect 13", "rbxassetid://75192344666220", "rbxassetid://75192344666220"},
        {"Effect 14", "rbxassetid://139646605021296", "rbxassetid://139646605021296"},
        {"Effect 15", "rbxassetid://133105930199997", "rbxassetid://133105930199997"},
        {"Effect 16", "rbxassetid://96482830256985", "rbxassetid://96482830256985"},
        {"Effect 17", "rbxassetid://107964624563909", "rbxassetid://107964624563909"},
        {"Effect 18", "rbxassetid://122185636007520", "rbxassetid://122185636007520"},
        {"Effect 19", "rbxassetid://130200330618832", "rbxassetid://130200330618832"},
        {"Effect 20", "rbxassetid://87265760472097", "rbxassetid://87265760472097"},
        {"Effect 21", "rbxassetid://125925535971201", "rbxassetid://125925535971201"},
        {"Effect 22", "rbxassetid://99196076742919", "rbxassetid://99196076742919"},
        {"Effect 23", "rbxassetid://80555494674270", "rbxassetid://80555494674270"},
        {"Effect 24", "rbxassetid://77364460442867", "rbxassetid://77364460442867"},
        {"Effect 25", "rbxassetid://84014330993791", "rbxassetid://84014330993791"},
        {"Effect 26", "rbxassetid://80081088131892", "rbxassetid://80081088131892"},
        {"Effect 27", "rbxassetid://70463296258416", "rbxassetid://70463296258416"},
        {"Effect 28", "rbxassetid://84683340454265", "rbxassetid://84683340454265"},
        {"Effect 29", "rbxassetid://110707827597886", "rbxassetid://110707827597886"},
        {"Effect 30", "rbxassetid://94615398600162", "rbxassetid://94615398600162"},
        {"Effect 31", "rbxassetid://136555497393349", "rbxassetid://136555497393349"},
        {"Effect 32", "rbxassetid://115660311620643", "rbxassetid://115660311620643"},
        {"Effect 33", "rbxassetid://87528090276578", "rbxassetid://87528090276578"},
        {"Effect 34", "rbxassetid://91090339346537", "rbxassetid://91090339346537"},
        {"Effect 35", "rbxassetid://104273334466284", "rbxassetid://104273334466284"},
        {"Effect 36", "rbxassetid://125877054664162", "rbxassetid://125877054664162"},
        {"Effect 37", "rbxassetid://99696281853254", "rbxassetid://99696281853254"},
        {"Effect 38", "rbxassetid://115091366896134", "rbxassetid://115091366896134"},
        {"Effect 39", "rbxassetid://118044368508403", "rbxassetid://118044368508403"},
        {"Effect 40", "rbxassetid://87279985695409", "rbxassetid://87279985695409"},
        {"Effect 41", "rbxassetid://88659120529974", "rbxassetid://88659120529974"},
        {"Effect 42", "rbxassetid://131354665961922", "rbxassetid://131354665961922"},
        {"Effect 43", "rbxassetid://126765746104314", "rbxassetid://126765746104314"},
        {"Effect 44", "rbxassetid://98327034347444", "rbxassetid://98327034347444"},
        {"Effect 45", "rbxassetid://110482556550211", "rbxassetid://110482556550211"},
        {"Effect 46", "rbxassetid://94239072077284", "rbxassetid://94239072077284"},
        {"FacilityGamer Cat", "rbxassetid://98980064486234", "rbxassetid://98980064486234"},
        {"Nezuko", "rbxassetid://98285238714079", "rbxassetid://98285238714079"},
        {"Tanjiro", "rbxassetid://85372624608084", "rbxassetid://85372624608084"},
        {"Inosuke", "rbxassetid://97417889091578", "rbxassetid://97417889091578"},
        {"Earrings", "rbxassetid://129016541533877", "rbxassetid://129016541533877"},
        {"Bamboo", "rbxassetid://103861126846931", "rbxassetid://103861126846931"},
        {"Gengar", "rbxassetid://124320703202272", "rbxassetid://124320703202272"},
        {"Green Flame", "rbxassetid://125577376734114", "rbxassetid://125577376734114"},
        {"Hello Kitty", "rbxassetid://133484432928988", "rbxassetid://133484432928988"},
        {"Heart Minecraft", "rbxassetid://88121396536824", "rbxassetid://88121396536824"},
        {"Skeleton Army", "rbxassetid://88014445293756", "rbxassetid://88014445293756"},
        {"Pokemon", "rbxassetid://127357504054794", "rbxassetid://127357504054794"},
        {"Pikachu", "rbxassetid://112770541700961", "rbxassetid://112770541700961"},
        {"Pikachu Exe", "rbxassetid://85484998460643", "rbxassetid://85484998460643"},
        {"Sharingan", "rbxassetid://119906553877197", "rbxassetid://119906553877197"},
        {"Fire Skull", "rbxassetid://88821202537004", "rbxassetid://88821202537004"},
        {"Banana", "rbxassetid://78357281892162", "rbxassetid://78357281892162"},
        {"Beam", "rbxassetid://120302408630480", "rbxassetid://120302408630480"},
        {"Dragao", "rbxassetid://95322519251239", "rbxassetid://95322519251239"},
        {"Gengar2", "rbxassetid://85800788294484", "rbxassetid://85800788294484"},
        {"Little", "rbxassetid://91770326809398", "rbxassetid://91770326809398"},
        {"Melody", "rbxassetid://86299667519942", "rbxassetid://86299667519942"},
        {"Gray", "rbxassetid://76905368249152", "rbxassetid://76905368249152"},
        {"Sheep", "rbxassetid://75625272935607", "rbxassetid://75625272935607"}
    }

    for _, data in ipairs(textures) do
        createTextureButton(data[1], data[2], data[3])
    end

    local boxJump, contentJump = CreateGroupbox(leftColH, "Button Jump")
    boxJump.BackgroundTransparency = 1
    boxJump.BorderSizePixel = 0
    boxJump.Size = UDim2.new(1,0,0,0)
    boxJump.AutomaticSize = Enum.AutomaticSize.Y
    Instance.new("UICorner", boxJump).CornerRadius = UDim.new(0,8)
    Instance.new("UIStroke", boxJump).Color = Color3.fromRGB(70,70,70)

    getgenv().FTF_JumpSkinID = getgenv().FTF_JumpSkinID or nil
    local jumpConns = {}
    local originalJumpData = nil
    local forceApplyJump = false

    local function GetJumpButton()
        local touchGui = playerGui:FindFirstChild("TouchGui")
        if not touchGui then return nil end
        local touchControlFrame = touchGui:FindFirstChild("TouchControlFrame", true)
        if not touchControlFrame then return nil end
        return touchControlFrame:FindFirstChild("JumpButton")
    end

    local function saveOriginalJump()
        local btn = GetJumpButton()
        if btn and not originalJumpData then
            originalJumpData = {
                Image = btn.Image,
                ImageRectOffset = btn.ImageRectOffset,
                ImageRectSize = btn.ImageRectSize,
                Size = btn.Size,
                ImageTransparency = btn.ImageTransparency
            }
        end
    end

    local function forceApplyJumpSkin()
        local btn = GetJumpButton()
        if btn and getgenv().FTF_JumpSkinID and forceApplyJump then
            btn.Image = getgenv().FTF_JumpSkinID
            btn.ImageRectOffset = Vector2.new(0, 0)
            btn.ImageRectSize = Vector2.new(0, 0)
            btn.Size = UDim2.new(0, 80, 0, 80)
            btn.ImageTransparency = 0
        end
    end

    local function startJumpProtection()
        for _, conn in pairs(jumpConns) do if conn then conn:Disconnect() end end
        jumpConns = {}
        local btn = GetJumpButton()
        if not btn then return end
        saveOriginalJump()
        forceApplyJump = true
        table.insert(jumpConns, R.RenderStepped:Connect(forceApplyJumpSkin))
        table.insert(jumpConns, btn:GetPropertyChangedSignal("Image"):Connect(function()
            if forceApplyJump and getgenv().FTF_JumpSkinID and btn.Image ~= getgenv().FTF_JumpSkinID then
                btn.Image = getgenv().FTF_JumpSkinID
                btn.ImageRectOffset = Vector2.new(0, 0)
                btn.ImageRectSize = Vector2.new(0, 0)
                btn.Size = UDim2.new(0, 80, 0, 80)
            end
        end))
        table.insert(jumpConns, btn.Activated:Connect(function() task.wait() forceApplyJumpSkin() end))
        table.insert(jumpConns, btn.MouseButton1Click:Connect(function() task.wait() forceApplyJumpSkin() end))
        forceApplyJumpSkin()
    end

    local function stopJumpProtection()
        forceApplyJump = false
        for _, conn in pairs(jumpConns) do if conn then conn:Disconnect() end end
        jumpConns = {}
        local btn = GetJumpButton()
        if btn and originalJumpData then
            btn.Image = originalJumpData.Image
            btn.ImageRectOffset = originalJumpData.ImageRectOffset
            btn.ImageRectSize = originalJumpData.ImageRectSize
            btn.Size = originalJumpData.Size
            btn.ImageTransparency = originalJumpData.ImageTransparency
        end
        getgenv().FTF_JumpSkinID = nil
    end

    local BUTTON_LIST = {
        {"Default", nil, ""},
        {"Nezuko", "rbxassetid://98285238714079", "rbxassetid://98285238714079"},
        {"Tanjiro", "rbxassetid://85372624608084", "rbxassetid://85372624608084"},
        {"Inosuke", "rbxassetid://97417889091578", "rbxassetid://97417889091578"},
        {"Gengar", "rbxassetid://124320703202272", "rbxassetid://124320703202272"},
        {"Green Flame", "rbxassetid://125577376734114", "rbxassetid://125577376734114"},
        {"Hello Kitty", "rbxassetid://133484432928988", "rbxassetid://133484432928988"},
        {"Heart Minecraft", "rbxassetid://88121396536824", "rbxassetid://88121396536824"},
        {"Skeleton Army", "rbxassetid://88014445293756", "rbxassetid://88014445293756"},
        {"Pokemon", "rbxassetid://127357504054794", "rbxassetid://127357504054794"},
        {"Pikachu", "rbxassetid://112770541700961", "rbxassetid://112770541700961"},
        {"Pikachu Exe", "rbxassetid://85484998460643", "rbxassetid://85484998460643"},
        {"Sharingan", "rbxassetid://119906553877197", "rbxassetid://119906553877197"},
        {"Fire Skull", "rbxassetid://88821202537004", "rbxassetid://88821202537004"},
        {"Banana", "rbxassetid://78357281892162", "rbxassetid://78357281892162"},
        {"Beam", "rbxassetid://120302408630480", "rbxassetid://120302408630480"},
        {"Dragao", "rbxassetid://95322519251239", "rbxassetid://95322519251239"},
        {"Gengar2", "rbxassetid://85800788294484", "rbxassetid://85800788294484"},
        {"Little", "rbxassetid://91770326809398", "rbxassetid://91770326809398"},
        {"Melody", "rbxassetid://86299667519942", "rbxassetid://86299667519942"},
        {"Gray", "rbxassetid://76905368249152", "rbxassetid://76905368249152"},
        {"Sheep", "rbxassetid://75625272935607", "rbxassetid://75625272935607"}
    }

    local scrollJump = Instance.new("ScrollingFrame", contentJump)
    scrollJump.Size = UDim2.new(1, 0, 0, 200)
    scrollJump.BackgroundTransparency = 1
    scrollJump.ScrollBarThickness = 4
    scrollJump.CanvasSize = UDim2.new(0, 0, 0, 0)
    scrollJump.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scrollJump.BorderSizePixel = 0

    local gridJump = Instance.new("UIGridLayout", scrollJump)
    gridJump.CellSize = UDim2.new(0, 50, 0, 50)
    gridJump.CellPadding = UDim2.new(0, 6, 0, 6)
    gridJump.SortOrder = Enum.SortOrder.LayoutOrder
    gridJump.HorizontalAlignment = Enum.HorizontalAlignment.Center

    for _, data in ipairs(BUTTON_LIST) do
        local btn = Instance.new("ImageButton", scrollJump)
        btn.BackgroundColor3 = Color3.fromRGB(0,0,0)
        btn.BackgroundTransparency = 0.35
        btn.BorderSizePixel = 0
        btn.Image = data[3] ~= "" and data[3] or ""
        btn.LayoutOrder = data[1] == "Default" and 0 or 1
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0,6)

        if data[1] == "Default" then
            local textLabel = Instance.new("TextLabel", btn)
            textLabel.Size = UDim2.new(1,0,1,0)
            textLabel.BackgroundTransparency = 1
            textLabel.Text = "Default"
            textLabel.Font = Enum.Font.GothamBold
            textLabel.TextSize = 11
            textLabel.TextColor3 = Color3.fromRGB(235,235,235)
        end

        btn.MouseButton1Click:Connect(function()
            if data[1] == "Default" then
                stopJumpProtection()
            else
                getgenv().FTF_JumpSkinID = data[2]
                startJumpProtection()
            end
            for _,v in pairs(scrollJump:GetChildren()) do
                if v:IsA("ImageButton") then
                    TweenService:Create(v,TweenInfo.new(0.15),{BackgroundColor3 = Color3.fromRGB(35,35,35)}):Play()
                end
            end
            TweenService:Create(btn,TweenInfo.new(0.15),{BackgroundColor3 = Color3.fromRGB(65,65,65)}):Play()
        end)
    end

    local boxFPS, contentFPS = CreateGroupbox(rightColH, "FPS Setting")
    boxFPS.BackgroundTransparency = 1
    boxFPS.BorderSizePixel = 0
    boxFPS.Size = UDim2.new(1,0,0,0)
    boxFPS.AutomaticSize = Enum.AutomaticSize.Y
    Instance.new("UICorner", boxFPS).CornerRadius = UDim.new(0,8)
    Instance.new("UIStroke", boxFPS).Color = Color3.fromRGB(70,70,70)
    Instance.new("UIListLayout", contentFPS).Padding = UDim.new(0, 8)

    do
        local fpsEnabled = false
        local originalSettings = {}
        local originalParts = {}
        local connections = {}

        local function disconnectAll()
            for _, conn in ipairs(connections) do
                pcall(function() conn:Disconnect() end)
            end
            table.clear(connections)
        end

        local function saveOriginal()
            local lighting = game:GetService("Lighting")

            local tech = nil
            if gethiddenproperty then
                local ok, val = pcall(gethiddenproperty, lighting, "Technology")
                if ok then tech = val end
            end

            originalSettings = {
                GlobalShadows = lighting.GlobalShadows,
                FogEnd = lighting.FogEnd,
                Technology = tech
            }

            local terrain = workspace:FindFirstChildOfClass("Terrain")
            if terrain then
                originalSettings.WaterWaveSize = terrain.WaterWaveSize
                originalSettings.WaterWaveSpeed = terrain.WaterWaveSpeed
                originalSettings.WaterReflectance = terrain.WaterReflectance
                originalSettings.WaterTransparency = terrain.WaterTransparency
            end

            table.clear(originalParts)
            for _, v in ipairs(workspace:GetDescendants()) do
                if v:IsA("BasePart") and not originalParts[v] then
                    originalParts[v] = {
                        Material = v.Material,
                        Reflectance = v.Reflectance,
                        CastShadow = v.CastShadow
                    }
                elseif (v:IsA("Decal") or v:IsA("Texture")) and not originalParts[v] then
                    originalParts[v] = {Transparency = v.Transparency}
                elseif (v:IsA("ParticleEmitter") or v:IsA("Trail")) and not originalParts[v] then
                    originalParts[v] = {Lifetime = v.Lifetime}
                elseif (v:IsA("Fire") or v:IsA("Smoke") or v:IsA("Sparkles")) and not originalParts[v] then
                    originalParts[v] = {Enabled = v.Enabled}
                end
            end
        end

        local function applyToInstance(v)
            if v:IsA("BasePart") then
                if not originalParts[v] then
                    originalParts[v] = {
                        Material = v.Material,
                        Reflectance = v.Reflectance,
                        CastShadow = v.CastShadow
                    }
                end
                v.Material = Enum.Material.SmoothPlastic
                v.Reflectance = 0
                v.CastShadow = false
            elseif v:IsA("Decal") or v:IsA("Texture") then
                if not originalParts[v] then originalParts[v] = {Transparency = v.Transparency} end
                v.Transparency = 1
            elseif v:IsA("ParticleEmitter") or v:IsA("Trail") then
                if not originalParts[v] then originalParts[v] = {Lifetime = v.Lifetime} end
                v.Lifetime = NumberRange.new(0)
            elseif v:IsA("Fire") or v:IsA("Smoke") or v:IsA("Sparkles") then
                if not originalParts[v] then originalParts[v] = {Enabled = v.Enabled} end
                v.Enabled = false
            end
        end

        local function applyFPSBoost()
            disconnectAll()

            if not next(originalSettings) then saveOriginal() end

            local lighting = game:GetService("Lighting")
            lighting.GlobalShadows = false
            lighting.FogEnd = 9e9

            if sethiddenproperty then
                pcall(sethiddenproperty, lighting, "Technology", Enum.Technology.Legacy)
            end

            local terrain = workspace:FindFirstChildOfClass("Terrain")
            if terrain then
                terrain.WaterWaveSize = 0
                terrain.WaterWaveSpeed = 0
                terrain.WaterReflectance = 0
                terrain.WaterTransparency = 1
            end

            for _, v in ipairs(workspace:GetDescendants()) do
                applyToInstance(v)
            end

            table.insert(connections, workspace.DescendantAdded:Connect(function(v)
                if not fpsEnabled then return end
                task.defer(function()
                    if v.Parent then
                        pcall(applyToInstance, v)
                    end
                end)
            end))
        end

        local function restoreFPS()
            disconnectAll()

            local lighting = game:GetService("Lighting")
            if originalSettings.GlobalShadows ~= nil then
                lighting.GlobalShadows = originalSettings.GlobalShadows
                lighting.FogEnd = originalSettings.FogEnd
                if originalSettings.Technology ~= nil and sethiddenproperty then
                    pcall(sethiddenproperty, lighting, "Technology", originalSettings.Technology)
                end
            end

            local terrain = workspace:FindFirstChildOfClass("Terrain")
            if terrain and originalSettings.WaterWaveSize ~= nil then
                terrain.WaterWaveSize = originalSettings.WaterWaveSize
                terrain.WaterWaveSpeed = originalSettings.WaterWaveSpeed
                terrain.WaterReflectance = originalSettings.WaterReflectance
                terrain.WaterTransparency = originalSettings.WaterTransparency
            end

            for obj, data in pairs(originalParts) do
                if obj and obj.Parent then
                    pcall(function()
                        if obj:IsA("BasePart") then
                            obj.Material = data.Material
                            obj.Reflectance = data.Reflectance
                            obj.CastShadow = data.CastShadow
                        elseif obj:IsA("Decal") or obj:IsA("Texture") then
                            obj.Transparency = data.Transparency
                        elseif obj:IsA("ParticleEmitter") or obj:IsA("Trail") then
                            obj.Lifetime = data.Lifetime
                        elseif obj:IsA("Fire") or obj:IsA("Smoke") or obj:IsA("Sparkles") then
                            obj.Enabled = data.Enabled
                        end
                    end)
                end
            end
            table.clear(originalParts)
            table.clear(originalSettings)
        end

        CreateToggle(contentFPS, "FPS Boost", false, function(enabled)
            fpsEnabled = enabled
            if enabled then applyFPSBoost() else restoreFPS() end
        end)
    end

    do
        local SkinColor = Color3.fromRGB(105,105,105)
        local skinEnabled = false
        local skinOriginal = {}
        local skinConnections = {}

        local function estaEmPastaIgnorada(obj)
            local current = obj
            while current do
                if current.Name == "PackedHammer" or current.Name == "PackedGemstone" or current.Name == "Hammer" or current.Name == "Gemstone" then return true end
                current = current.Parent
            end
            return false
        end

        local function salvarSkin(character)
            if skinOriginal[character] then return end
            local data = {}
            for _, obj in ipairs(character:GetDescendants()) do
                if obj:IsA("BasePart") then data[obj] = {Color = obj.Color, Material = obj.Material, Reflectance = obj.Reflectance}
                elseif obj:IsA("Decal") or obj:IsA("Texture") then data[obj] = {Texture = obj.Texture}
                elseif obj:IsA("MeshPart") then data[obj] = {TextureID = obj.TextureID, Color = obj.Color, Material = obj.Material}
                elseif obj:IsA("SpecialMesh") then data[obj] = {TextureId = obj.TextureId, VertexColor = obj.VertexColor}
                elseif obj:IsA("Shirt") then data[obj] = {ShirtTemplate = obj.ShirtTemplate}
                elseif obj:IsA("Pants") then data[obj] = {PantsTemplate = obj.PantsTemplate}
                elseif obj:IsA("ShirtGraphic") then data[obj] = {Graphic = obj.Graphic} end
            end
            skinOriginal[character] = data
        end

        local function aplicarSkin(character)
            salvarSkin(character)
            local data = skinOriginal[character]
            if not data then return end
            local vColor = Vector3.new(SkinColor.R, SkinColor.G, SkinColor.B)
            for obj, _ in pairs(data) do
                if obj and obj.Parent and not estaEmPastaIgnorada(obj) then
                    if obj:IsA("BasePart") then obj.Color = SkinColor obj.Material = Enum.Material.SmoothPlastic obj.Reflectance = 0 end
                    if obj:IsA("Decal") or obj:IsA("Texture") then obj.Texture = "" end
                    if obj:IsA("MeshPart") then obj.TextureID = "" obj.Color = SkinColor obj.Material = Enum.Material.SmoothPlastic end
                    if obj:IsA("SpecialMesh") then obj.TextureId = "" obj.VertexColor = vColor end
                    if obj:IsA("Shirt") then obj.ShirtTemplate = "" end
                    if obj:IsA("Pants") then obj.PantsTemplate = "" end
                    if obj:IsA("ShirtGraphic") then obj.Graphic = "" end
                end
            end
        end

        local function restaurarSkin(character)
            local data = skinOriginal[character]
            if not data then return end
            for obj, props in pairs(data) do
                if obj and obj.Parent then
                    if obj:IsA("BasePart") then obj.Color = props.Color obj.Material = props.Material obj.Reflectance = props.Reflectance end
                    if obj:IsA("Decal") or obj:IsA("Texture") then obj.Texture = props.Texture or "" end
                    if obj:IsA("MeshPart") then obj.TextureID = props.TextureID or "" obj.Color = props.Color obj.Material = props.Material end
                    if obj:IsA("SpecialMesh") then obj.TextureId = props.TextureId or "" obj.VertexColor = props.VertexColor end
                    if obj:IsA("Shirt") then obj.ShirtTemplate = props.ShirtTemplate or "" end
                    if obj:IsA("Pants") then obj.PantsTemplate = props.PantsTemplate or "" end
                    if obj:IsA("ShirtGraphic") then obj.Graphic = props.Graphic or "" end
                end
            end
        end

        local function reaplicarTudo()
            for char, _ in pairs(skinOriginal) do
                aplicarSkin(char)
            end
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr.Character and not skinOriginal[plr.Character] then
                    aplicarSkin(plr.Character)
                end
            end
        end

        local function onCharacterSkin(char) 
            if skinEnabled then aplicarSkin(char) end
        end

        local function startSkin()
            skinEnabled = true
            for _, c in ipairs(skinConnections) do pcall(function() c:Disconnect() end) end
            table.clear(skinConnections)
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr.Character then aplicarSkin(plr.Character) end
                table.insert(skinConnections, plr.CharacterAdded:Connect(onCharacterSkin))
            end
            table.insert(skinConnections, Players.PlayerAdded:Connect(function(plr)
                table.insert(skinConnections, plr.CharacterAdded:Connect(onCharacterSkin))
            end))
        end

        local function stopSkin()
            skinEnabled = false
            for char, _ in pairs(skinOriginal) do restaurarSkin(char) end
            table.clear(skinOriginal)
            for _, c in ipairs(skinConnections) do pcall(function() c:Disconnect() end) end
            table.clear(skinConnections)
        end

        CreateToggle(contentFPS, "Gray Character", false, function(enabled)
            if enabled then
                startSkin()
            else
                stopSkin()
            end
        end)

        do
            local h, s, v = SkinColor:ToHSV()
            local holder = Instance.new("Frame")
            holder.Name = "SkinColor_Holder"
            holder.BackgroundTransparency = 1
            holder.Size = UDim2.new(1, 0, 0, 0)
            holder.AutomaticSize = Enum.AutomaticSize.Y
            holder.ClipsDescendants = false
            holder.ZIndex = 5
            holder.Parent = contentFPS
            local holderLayout = Instance.new("UIListLayout", holder)
            holderLayout.FillDirection = Enum.FillDirection.Vertical
            holderLayout.Padding = UDim.new(0, 6)
            holderLayout.SortOrder = Enum.SortOrder.LayoutOrder

            local row = Instance.new("Frame")
            row.Name = "Skin Color"
            row.BackgroundTransparency = 1
            row.Size = UDim2.new(1, 0, 0, 28)
            row.LayoutOrder = 1
            row.Parent = holder

            local label = Instance.new("TextLabel")
            label.BackgroundTransparency = 1
            label.Size = UDim2.new(1, -40, 1, 0)
            label.Font = Enum.Font.GothamBold
            label.TextSize = 13
            label.TextColor3 = Color3.fromRGB(180, 180, 180)
            label.TextXAlignment = Enum.TextXAlignment.Left
            label.Text = "Skin Color"
            label.Parent = row

            local preview = Instance.new("TextButton")
            preview.BackgroundColor3 = SkinColor
            preview.Size = UDim2.new(0, 26, 0, 22)
            preview.Position = UDim2.new(1, -26, 0, 3)
            preview.Text = ""
            preview.AutoButtonColor = false
            preview.ZIndex = 5
            preview.Parent = row
            Instance.new("UICorner", preview).CornerRadius = UDim.new(0, 4)
            Instance.new("UIStroke", preview).Color = Color3.fromRGB(70, 70, 70)

            local picker = Instance.new("Frame")
            picker.Name = "Picker"
            picker.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
            picker.Size = UDim2.new(1, 0, 0, 130)
            picker.Visible = false
            picker.LayoutOrder = 2
            picker.ZIndex = 5
            picker.Parent = holder
            Instance.new("UICorner", picker).CornerRadius = UDim.new(0, 8)
            Instance.new("UIStroke", picker).Color = Color3.fromRGB(70, 70, 70)

            local svBox = Instance.new("ImageButton")
            svBox.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
            svBox.Position = UDim2.new(0, 10, 0, 10)
            svBox.Size = UDim2.new(1, -42, 0, 110)
            svBox.AutoButtonColor = false
            svBox.Parent = picker
            Instance.new("UICorner", svBox).CornerRadius = UDim.new(0, 6)

            local whiteOverlay = Instance.new("Frame")
            whiteOverlay.BackgroundColor3 = Color3.new(1, 1, 1)
            whiteOverlay.BorderSizePixel = 0
            whiteOverlay.Size = UDim2.new(1, 0, 1, 0)
            whiteOverlay.ZIndex = 7
            whiteOverlay.Active = false
            whiteOverlay.Parent = svBox
            Instance.new("UICorner", whiteOverlay).CornerRadius = UDim.new(0, 6)
            local satGrad = Instance.new("UIGradient")
            satGrad.Rotation = 0
            satGrad.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(1, 1, 1))
            satGrad.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1)})
            satGrad.Parent = whiteOverlay

            local valFrame = Instance.new("Frame")
            valFrame.BackgroundColor3 = Color3.new(0, 0, 0)
            valFrame.BorderSizePixel = 0
            valFrame.Size = UDim2.new(1, 0, 1, 0)
            valFrame.ZIndex = 8
            valFrame.Active = false
            valFrame.Parent = svBox
            Instance.new("UICorner", valFrame).CornerRadius = UDim.new(0, 6)
            local valGrad = Instance.new("UIGradient")
            valGrad.Rotation = 90
            valGrad.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0)})
            valGrad.Parent = valFrame

            local svCursor = Instance.new("Frame")
            svCursor.Size = UDim2.new(0, 14, 0, 14)
            svCursor.BackgroundTransparency = 1
            svCursor.ZIndex = 9
            svCursor.Parent = svBox
            local svInner = Instance.new("Frame")
            svInner.Size = UDim2.new(1, -4, 1, -4)
            svInner.Position = UDim2.new(0, 2, 0, 2)
            svInner.BackgroundTransparency = 1
            svInner.Parent = svCursor
            Instance.new("UICorner", svInner).CornerRadius = UDim.new(1, 0)
            local svStroke = Instance.new("UIStroke", svInner)
            svStroke.Color = Color3.fromRGB(255, 255, 255)
            svStroke.Thickness = 2

            local hueBar = Instance.new("ImageButton")
            hueBar.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            hueBar.Position = UDim2.new(1, -22, 0, 10)
            hueBar.Size = UDim2.new(0, 12, 0, 110)
            hueBar.AutoButtonColor = false
            hueBar.Parent = picker
            Instance.new("UICorner", hueBar).CornerRadius = UDim.new(1, 0)
            local hueGrad = Instance.new("UIGradient")
            hueGrad.Rotation = 90
            hueGrad.Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.fromHSV(0, 1, 1)),
                ColorSequenceKeypoint.new(0.16, Color3.fromHSV(0.16, 1, 1)),
                ColorSequenceKeypoint.new(0.33, Color3.fromHSV(0.33, 1, 1)),
                ColorSequenceKeypoint.new(0.5, Color3.fromHSV(0.5, 1, 1)),
                ColorSequenceKeypoint.new(0.66, Color3.fromHSV(0.66, 1, 1)),
                ColorSequenceKeypoint.new(0.83, Color3.fromHSV(0.83, 1, 1)),
                ColorSequenceKeypoint.new(1, Color3.fromHSV(1, 1, 1)),
            })
            hueGrad.Parent = hueBar

            local hueCursor = Instance.new("Frame")
            hueCursor.AnchorPoint = Vector2.new(0, 0.5)
            hueCursor.Size = UDim2.new(1, 6, 0, 6)
            hueCursor.Position = UDim2.new(0, -3, 0, 0)
            hueCursor.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            hueCursor.BorderSizePixel = 0
            hueCursor.ZIndex = 10
            hueCursor.Active = false
            hueCursor.Parent = hueBar
            Instance.new("UICorner", hueCursor).CornerRadius = UDim.new(0, 2)
            Instance.new("UIStroke", hueCursor).Color = Color3.fromRGB(0, 0, 0)

            local colorDebounce = false
            local function updateVisual()
                local color = Color3.fromHSV(h, s, v)
                preview.BackgroundColor3 = color
                svBox.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
                svCursor.Position = UDim2.new(s, -7, 1 - v, -7)
                hueCursor.Position = UDim2.new(0, -4, math.clamp(h, 0.03, 0.97), 0)
                SkinColor = color
                if skinEnabled and not colorDebounce then
                    colorDebounce = true
                    task.delay(0.1, function()
                        colorDebounce = false
                        reaplicarTudo()
                    end)
                end
            end

            local draggingSV = false
            local draggingHue = false

            local function updateSV(input)
                local pos = svBox.AbsolutePosition
                local size = svBox.AbsoluteSize
                s = math.clamp((input.Position.X - pos.X) / size.X, 0, 1)
                v = 1 - math.clamp((input.Position.Y - pos.Y) / size.Y, 0, 1)
                updateVisual()
            end
            local function updateHue(input)
                local pos = hueBar.AbsolutePosition
                local size = hueBar.AbsoluteSize
                h = math.clamp((input.Position.Y - pos.Y) / size.Y, 0, 1)
                updateVisual()
            end

            svBox.InputBegan:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then draggingSV = true updateSV(input) end
            end)
            hueBar.InputBegan:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then draggingHue = true updateHue(input) end
            end)
            UIS.InputChanged:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
                    if draggingSV then updateSV(input) end
                    if draggingHue then updateHue(input) end
                end
            end)
            UIS.InputEnded:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then draggingSV = false draggingHue = false end
            end)
            preview.MouseButton1Click:Connect(function()
                picker.Visible = not picker.Visible
            end)
            updateVisual()
        end
    end

if not getgenv().CrosshairState then
    getgenv().CrosshairState = {
        Size = 30,
        Crosshair = nil
    }
end
local State = getgenv().CrosshairState
local playerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local boxSettings, contentSettings = CreateGroupbox(rightColH, "Crosshair")
boxSettings.BackgroundColor3 = Color3.fromRGB(0,0,0)
boxSettings.BackgroundTransparency = 1
boxSettings.Size = UDim2.new(1, 0, 0, 280)
boxSettings.AutomaticSize = Enum.AutomaticSize.None
Instance.new("UICorner", boxSettings).CornerRadius = UDim.new(0,8)
Instance.new("UIStroke", boxSettings).Color = Color3.fromRGB(70,70,70)

local list = Instance.new("UIListLayout", contentSettings)
list.Padding = UDim.new(0, 8)

local function CreateCustomCursor(id, size)
    local old = playerGui:FindFirstChild("CustomCursorGui")
    if old then old:Destroy() end

    if id == "0" then
        UserInputService.MouseIconEnabled = true
        State.Crosshair = nil
        return
    end

    UserInputService.MouseIconEnabled = false
    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "CustomCursorGui"
    screenGui.IgnoreGuiInset = true
    screenGui.ResetOnSpawn = false
    screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    screenGui.Parent = playerGui

    local cursorImage = Instance.new("ImageLabel")
    cursorImage.Size = UDim2.new(0, size or State.Size, 0, size or State.Size)
    cursorImage.BackgroundTransparency = 1
    cursorImage.Image = "rbxassetid://".. id
    cursorImage.AnchorPoint = Vector2.new(0.5, 0.5)
    cursorImage.Position = UDim2.new(0.5, 0, 0.5, 0)
    cursorImage.ZIndex = 999
    cursorImage.Parent = screenGui

    State.Crosshair = cursorImage
end

local inputHolder = Instance.new("Frame", contentSettings)
inputHolder.Size = UDim2.new(1, 0, 0, 30)
inputHolder.BackgroundTransparency = 1

local textBox = Instance.new("TextBox", inputHolder)
textBox.Size = UDim2.new(1, -70, 1, 0)
textBox.BackgroundColor3 = Color3.fromRGB(0,0,0)
textBox.BackgroundTransparency = 0.35
textBox.TextColor3 = Color3.fromRGB(220,220,220)
textBox.Font = Enum.Font.Gotham
textBox.TextSize = 12
textBox.PlaceholderText = "Enter Texture ID..."
textBox.Text = ""
textBox.ClearTextOnFocus = false
Instance.new("UICorner", textBox).CornerRadius = UDim.new(0,6)

local applyBtn = Instance.new("TextButton", inputHolder)
applyBtn.Size = UDim2.new(0, 65, 1, 0)
applyBtn.Position = UDim2.new(1, -65, 0, 0)
applyBtn.BackgroundColor3 = Color3.fromRGB(0,0,0)
applyBtn.BackgroundTransparency = 0
applyBtn.TextColor3 = Color3.fromRGB(220,220,220)
applyBtn.Font = Enum.Font.GothamBold
applyBtn.TextSize = 12
applyBtn.Text = "Apply"
Instance.new("UICorner", applyBtn).CornerRadius = UDim.new(0,6)

applyBtn.MouseButton1Click:Connect(function()
    local id = textBox.Text:match("%d+")
    if id then CreateCustomCursor(id) end
end)

local sliderBack = Instance.new("Frame", contentSettings)
sliderBack.Size = UDim2.new(1, 0, 0, 4)
sliderBack.BackgroundColor3 = Color3.fromRGB(50,50,50)
sliderBack.BorderSizePixel = 0
Instance.new("UICorner", sliderBack).CornerRadius = UDim.new(1,0)

local sliderFill = Instance.new("Frame", sliderBack)
sliderFill.Size = UDim2.new((State.Size - 10) / 70, 0, 1, 0)
sliderFill.BackgroundColor3 = Color3.fromRGB(200,200,200)
sliderFill.BorderSizePixel = 0
Instance.new("UICorner", sliderFill).CornerRadius = UDim.new(1,0)

local knob = Instance.new("Frame", sliderBack)
knob.Size = UDim2.new(0,12,0,12)
knob.Position = UDim2.new((State.Size - 10) / 70, 0, 0.5, 0)
knob.AnchorPoint = Vector2.new(0.5,0.5)
knob.BackgroundColor3 = Color3.fromRGB(200,200,200)
knob.BorderSizePixel = 0
Instance.new("UICorner", knob).CornerRadius = UDim.new(0,2)

local knobBtn = Instance.new("TextButton", knob)
knobBtn.Size = UDim2.new(1, 0, 1, 0)
knobBtn.BackgroundTransparency = 1
knobBtn.Text = ""
knobBtn.ZIndex = 2

local dragging = false
local function UpdateSlider(input)
    local percent = math.clamp((input.Position.X - sliderBack.AbsolutePosition.X) / sliderBack.AbsoluteSize.X, 0, 1)
    State.Size = math.floor(10 + percent * 70)

    TweenService:Create(sliderFill, TweenInfo.new(0.1, Enum.EasingStyle.Quad), {
        Size = UDim2.new(percent, 0, 1, 0)
    }):Play()
    TweenService:Create(knob, TweenInfo.new(0.1, Enum.EasingStyle.Quad), {
        Position = UDim2.new(percent, 0, 0.5, 0)
    }):Play()

    if State.Crosshair then
        State.Crosshair.Size = UDim2.new(0, State.Size, 0, State.Size)
    end
end

knobBtn.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        TweenService:Create(knob, TweenInfo.new(0.1), {Size = UDim2.new(0, 14, 0, 14)}):Play()
    end
end)
sliderBack.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        UpdateSlider(input)
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
        TweenService:Create(knob, TweenInfo.new(0.1), {Size = UDim2.new(0, 12, 0, 12)}):Play()
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        UpdateSlider(input)
    end
end)

local spacer = Instance.new("Frame", contentSettings)
spacer.Size = UDim2.new(1, 0, 0, 1)
spacer.BackgroundTransparency = 1

local scrollGrid = Instance.new("ScrollingFrame", contentSettings)
scrollGrid.Size = UDim2.new(1, 0, 0, 165)
scrollGrid.BackgroundTransparency = 1
scrollGrid.BorderSizePixel = 0
scrollGrid.ScrollBarThickness = 3
scrollGrid.ScrollBarImageColor3 = Color3.fromRGB(120,120,120)
scrollGrid.AutomaticCanvasSize = Enum.AutomaticSize.Y
scrollGrid.ClipsDescendants = true

local gridLayout = Instance.new("UIGridLayout", scrollGrid)
gridLayout.CellPadding = UDim2.new(0, 5, 0, 5)
gridLayout.CellSize = UDim2.new(0, 50, 0, 50)
gridLayout.FillDirection = Enum.FillDirection.Horizontal
gridLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
gridLayout.SortOrder = Enum.SortOrder.LayoutOrder

local crosshairs = {
    {"0", 30},
        {"15368174199", 32},
        {"12701650945", 32},
        {"119350232226515", 32},
        {"5060823578", 32},
        {"9896571799", 32},
        {"139654963330788", 32},
        {"13441649168", 32},
        {"88005681147215", 32},
        {"128926155948846", 32},
        {"95348763251820", 32},
        {"138513473967293", 32},
        {"82043397777881", 32},
        {"84583215296063", 32},
        {"120058675182639", 32},
        {"130210380679877", 32},
        {"115877213393063", 32},
        {"133579119074302", 32},
        {"137970082797101", 32},
        {"116865736993300", 32},
        {"70613337612134", 32},
        {"75670552980458", 32},
        {"100822311002882", 32},
        {"135331308026486", 32},
        {"91090339346537", 32},
        {"99626703938913", 32},
        {"112195317343485", 32},
        {"89746976355403", 32},
        {"132191954497107", 32},
        {"93050147531878", 32},
        {"88343941218179", 32},
        {"81277812126144", 32},
        {"131422226977434", 32},
        {"116499481211766", 32},
        {"139192004969086", 32},
        {"115820239502902", 32},
        {"120310742918528", 32},
        {"136950673657024", 32},
        {"70605770897445", 32},
        {"139757643584831", 32},
        {"110628249969845", 32},
        {"93399485814906", 32},
        {"113798148406809", 32},
        {"106639141298923", 32},
        {"72220923266288", 32},
        {"82286577776735", 32},
        {"109488705276896", 32},
        {"72254979333116", 32},
        {"127864951260720", 32},
        {"101384469724691", 32},
        {"124452821551584", 32},
        {"131055002280367", 32},
        {"78294835549441", 32},
        {"123505599804904", 32},
        {"89904973294948", 32},
        {"92210699714458", 32},
        {"117792166125612", 32},
        {"126904800610954", 32},
        {"98387861703675", 32},
        {"123835544338156", 32},
        {"121119061815558", 32},
        {"120412295822517", 32},
        {"124330770354006", 32},
        {"110144177338957", 32},
        {"70916441648356", 32},
        {"87221997499891", 32},
        {"107141720811781", 20},
        {"123251498254248", 20},
        {"98472165787527", 20},
        {"124717991062973", 20},
        {"79131555594807", 20},
        {"128172876968221", 20},
        {"108999407533236", 20},
        {"133609476736972", 20},
        {"73733909030062", 20},
        {"94442637068173", 20},
        {"83854134929412", 20},
        {"85372624608084", 40},
        {"129016541533877", 30},
        {"98285238714079", 40},
        {"103861126846931", 30},
        {"97417889091578", 40},
        {"85605196873114", 30}
    }

for _, data in ipairs(crosshairs) do
    local btn = Instance.new("ImageButton", scrollGrid)
    btn.Size = UDim2.new(0, 50, 0, 50)
    btn.BackgroundColor3 = Color3.fromRGB(0,0,0)
    btn.BackgroundTransparency = 0.65
    btn.Image = data[1] == "0" and "" or "rbxassetid://".. data[1]
    btn.ScaleType = Enum.ScaleType.Fit
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0,6)

    if data[1] == "0" then
        local label = Instance.new("TextLabel", btn)
        label.Size = UDim2.new(1,0,1,0)
        label.BackgroundTransparency = 1
        label.Text = "Default"
        label.Font = Enum.Font.GothamBold
        label.TextSize = 10
        label.TextColor3 = Color3.fromRGB(200,200,200)
    end

    btn.MouseButton1Click:Connect(function()
        CreateCustomCursor(data[1], data[2])
    end)

    btn.MouseEnter:Connect(function()
        TweenService:Create(btn, TweenInfo.new(0.1), {BackgroundTransparency = 0.1}):Play()
    end)
    btn.MouseLeave:Connect(function()
        TweenService:Create(btn, TweenInfo.new(0.1), {BackgroundTransparency = 0.35}):Play()
    end)
end

    local boxJump, contentJump = CreateGroupbox(rightColH, "Button Jump V2")
    boxJump.BackgroundTransparency = 1
    boxJump.BorderSizePixel = 0
    boxJump.Size = UDim2.new(1,0,0,0)
    boxJump.AutomaticSize = Enum.AutomaticSize.Y
    Instance.new("UICorner", boxJump).CornerRadius = UDim.new(0,8)
    Instance.new("UIStroke", boxJump).Color = Color3.fromRGB(70,70,70)

    getgenv().FTF_JumpSkinID = getgenv().FTF_JumpSkinID or nil
    local jumpConns = {}
    local originalJumpData = nil
    local forceApplyJump = false

    local function GetJumpButton()
        local touchGui = playerGui:FindFirstChild("TouchGui")
        if not touchGui then return nil end
        local touchControlFrame = touchGui:FindFirstChild("TouchControlFrame", true)
        if not touchControlFrame then return nil end
        return touchControlFrame:FindFirstChild("JumpButton")
    end

    local function saveOriginalJump()
        local btn = GetJumpButton()
        if btn and not originalJumpData then
            originalJumpData = {
                Image = btn.Image,
                ImageRectOffset = btn.ImageRectOffset,
                ImageRectSize = btn.ImageRectSize,
                Size = btn.Size,
                ImageTransparency = btn.ImageTransparency
            }
        end
    end

    local function forceApplyJumpSkin()
        local btn = GetJumpButton()
        if btn and getgenv().FTF_JumpSkinID and forceApplyJump then
            btn.Image = getgenv().FTF_JumpSkinID
            btn.ImageRectOffset = Vector2.new(0, 0)
            btn.ImageRectSize = Vector2.new(0, 0)
            btn.Size = UDim2.new(0, 80, 0, 80)
            btn.ImageTransparency = 0
        end
    end

    local function startJumpProtection()
        for _, conn in pairs(jumpConns) do if conn then conn:Disconnect() end end
        jumpConns = {}
        local btn = GetJumpButton()
        if not btn then return end
        saveOriginalJump()
        forceApplyJump = true
        table.insert(jumpConns, R.RenderStepped:Connect(forceApplyJumpSkin))
        table.insert(jumpConns, btn:GetPropertyChangedSignal("Image"):Connect(function()
            if forceApplyJump and getgenv().FTF_JumpSkinID and btn.Image ~= getgenv().FTF_JumpSkinID then
                btn.Image = getgenv().FTF_JumpSkinID
                btn.ImageRectOffset = Vector2.new(0, 0)
                btn.ImageRectSize = Vector2.new(0, 0)
                btn.Size = UDim2.new(0, 80, 0, 80)
            end
        end))
        table.insert(jumpConns, btn.Activated:Connect(function() task.wait() forceApplyJumpSkin() end))
        table.insert(jumpConns, btn.MouseButton1Click:Connect(function() task.wait() forceApplyJumpSkin() end))
        forceApplyJumpSkin()
    end

    local function stopJumpProtection()
        forceApplyJump = false
        for _, conn in pairs(jumpConns) do if conn then conn:Disconnect() end end
        jumpConns = {}
        local btn = GetJumpButton()
        if btn and originalJumpData then
            btn.Image = originalJumpData.Image
            btn.ImageRectOffset = originalJumpData.ImageRectOffset
            btn.ImageRectSize = originalJumpData.ImageRectSize
            btn.Size = originalJumpData.Size
            btn.ImageTransparency = originalJumpData.ImageTransparency
        end
        getgenv().FTF_JumpSkinID = nil
    end
    
    local BUTTON_LIST = {
        {"Default", nil, ""},
        {"Button 1", "rbxassetid://126321670529682", "rbxassetid://126321670529682"},
        {"Button 2", "rbxassetid://77430663366893", "rbxassetid://77430663366893"},
        {"Button 3", "rbxassetid://115979689020396", "rbxassetid://115979689020396"},
        {"Button 4", "rbxassetid://101678026501268", "rbxassetid://101678026501268"},
        {"Button 5", "rbxassetid://100604012502918", "rbxassetid://100604012502918"},
        {"Button 6", "rbxassetid://107988778180975", "rbxassetid://107988778180975"},
        {"Button 7", "rbxassetid://106355869384286", "rbxassetid://106355869384286"},
        {"Button 8", "rbxassetid://119823685069603", "rbxassetid://119823685069603"},
        {"Button 9", "rbxassetid://127937285343472", "rbxassetid://127937285343472"},
    }

    local scrollJump = Instance.new("ScrollingFrame", contentJump)
    scrollJump.Size = UDim2.new(1, 0, 0, 200)
    scrollJump.BackgroundTransparency = 1
    scrollJump.ScrollBarThickness = 4
    scrollJump.CanvasSize = UDim2.new(0, 0, 0, 0)
    scrollJump.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scrollJump.BorderSizePixel = 0

    local gridJump = Instance.new("UIGridLayout", scrollJump)
    gridJump.CellSize = UDim2.new(0, 50, 0, 50)
    gridJump.CellPadding = UDim2.new(0, 6, 0, 6)
    gridJump.SortOrder = Enum.SortOrder.LayoutOrder
    gridJump.HorizontalAlignment = Enum.HorizontalAlignment.Center

    for _, data in ipairs(BUTTON_LIST) do
        local btn = Instance.new("ImageButton", scrollJump)
        btn.BackgroundColor3 = Color3.fromRGB(0,0,0)
        btn.BackgroundTransparency = 0.35
        btn.BorderSizePixel = 0
        btn.Image = data[3] ~= "" and data[3] or ""
        btn.LayoutOrder = data[1] == "Default" and 0 or 1
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0,6)

        if data[1] == "Default" then
            local textLabel = Instance.new("TextLabel", btn)
            textLabel.Size = UDim2.new(1,0,1,0)
            textLabel.BackgroundTransparency = 1
            textLabel.Text = "Default"
            textLabel.Font = Enum.Font.GothamBold
            textLabel.TextSize = 11
            textLabel.TextColor3 = Color3.fromRGB(235,235,235)
        end

        btn.MouseButton1Click:Connect(function()
            if data[1] == "Default" then
                stopJumpProtection()
            else
                getgenv().FTF_JumpSkinID = data[2]
                startJumpProtection()
            end
            for _,v in pairs(scrollJump:GetChildren()) do
                if v:IsA("ImageButton") then
                    TweenService:Create(v,TweenInfo.new(0.15),{BackgroundColor3 = Color3.fromRGB(35,35,35)}):Play()
                end
            end
            TweenService:Create(btn,TweenInfo.new(0.15),{BackgroundColor3 = Color3.fromRGB(65,65,65)}):Play()
        end)
    end    
end

do
    local HttpService = game:GetService("HttpService")
    local Lighting = game:GetService("Lighting")
    local TweenService = game:GetService("TweenService")
    local UserInputService = game:GetService("UserInputService")
    local RunService = game:GetService("RunService")
    local Players = game:GetService("Players")
    local LocalPlayer = Players.LocalPlayer

    local settingsPageH = pages["Fog"]
    settingsPageH:ClearAllChildren()

    local columnsH = Instance.new("Frame", settingsPageH)
    columnsH.Size = UDim2.new(1, 0, 0, 0)
    columnsH.AutomaticSize = Enum.AutomaticSize.Y
    columnsH.BackgroundTransparency = 1

    local leftColH = Instance.new("Frame", columnsH)
    leftColH.Size = UDim2.new(0.5, -13, 0, 0)
    leftColH.AutomaticSize = Enum.AutomaticSize.Y
    leftColH.BackgroundTransparency = 1
    Instance.new("UIListLayout", leftColH).Padding = UDim.new(0, 10)

    local rightColH = Instance.new("Frame", columnsH)
    rightColH.Size = UDim2.new(0.5, -15, 0, 0)
    rightColH.Position = UDim2.new(0.5, 1, 0, 0)
    rightColH.AutomaticSize = Enum.AutomaticSize.Y
    rightColH.BackgroundTransparency = 1
    Instance.new("UIListLayout", rightColH).Padding = UDim.new(0, 10)

local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")

local sliderRefs = {}

local function CreateSlider(parent, name, min, max, default, callback)
    local holder = Instance.new("Frame", parent)
    holder.Size = UDim2.new(1,0,0,52)
    holder.BackgroundTransparency = 1

    local label = Instance.new("TextLabel", holder)
    label.Size = UDim2.new(1,0,0,20)
    label.BackgroundTransparency = 1
    label.Text = name..": ".. string.format("%.2f", default)
    label.Font = Enum.Font.Gotham
    label.TextSize = 14
    label.TextColor3 = Color3.fromRGB(220,220,220)
    label.TextXAlignment = Enum.TextXAlignment.Left

    local sliderBg = Instance.new("Frame", holder)
    sliderBg.Size = UDim2.new(1,0,0,8)
    sliderBg.Position = UDim2.new(0,0,0,26)
    sliderBg.BackgroundColor3 = Color3.fromRGB(50,50,50)
    sliderBg.BorderSizePixel = 0
    sliderBg.ZIndex = 1
    Instance.new("UICorner", sliderBg).CornerRadius = UDim.new(1,0)

    local percent = math.clamp((default - min) / (max - min), 0, 1)

    local sliderFill = Instance.new("Frame", sliderBg)
    sliderFill.Size = UDim2.new(percent,0,1,0)
    sliderFill.BackgroundColor3 = Color3.fromRGB(255,255,255)
    sliderFill.BorderSizePixel = 0
    sliderFill.ZIndex = 2
    Instance.new("UICorner", sliderFill).CornerRadius = UDim.new(1,0)

    local gradient = Instance.new("UIGradient", sliderFill)
    gradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(180, 180, 180)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 255, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(180, 180, 180))
    })
    gradient.Rotation = 90

    sliderRefs[name] = {label = label, fill = sliderFill, min = min, max = max}

    local dragging = false
    local function updateSlider(xPos)
        local newPercent = math.clamp((xPos - sliderBg.AbsolutePosition.X) / sliderBg.AbsoluteSize.X, 0, 1)
        local value = min + (newPercent * (max - min))
        label.Text = name..": ".. string.format("%.2f", value)
        callback(value)
        TweenService:Create(sliderFill, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = UDim2.new(newPercent,0,1,0)}):Play()
    end

    sliderBg.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            updateSlider(input.Position.X)
        end
    end)

    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            updateSlider(input.Position.X)
        end
    end)
end

local function resetSlider(name, value)
    local ref = sliderRefs[name]
    if not ref then return end
    local percent = math.clamp((value - ref.min) / (ref.max - ref.min), 0, 1)
    ref.label.Text = name.. ": ".. string.format("%.2f", value)

    TweenService:Create(ref.fill, TweenInfo.new(0.08), {BackgroundColor3 = Color3.fromRGB(220,220,220)}):Play()
    task.wait(0.08)
    TweenService:Create(ref.fill, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = UDim2.new(percent,0,1,0), BackgroundColor3 = Color3.fromRGB(255,255,255)}):Play()
end

local boxColor, contentColor = CreateGroupbox(leftColH, "Calibration")
boxColor.BackgroundColor3 = Color3.fromRGB(30,30,30)
boxColor.BackgroundTransparency = 1
boxColor.BorderSizePixel = 0
boxColor.Size = UDim2.new(1,0,0,340)
boxColor.ClipsDescendants = false
Instance.new("UICorner", boxColor).CornerRadius = UDim.new(0,8)
contentColor.ClipsDescendants = false
Instance.new("UIStroke", boxColor).Color = Color3.fromRGB(0,0,0)
Instance.new("UIListLayout", contentColor).Padding = UDim.new(0, 8)

local FILE_NAME = "ColorCalibration.json"
local defaultData = {
    Enabled = false,
    Color = {255, 255, 255},
    Brightness = 0,
    Contrast = 0,
    Saturation = 0,
    Exposure = 0,
    Temperature = 0,
    Blur = 0
}

getgenv().FTF_Calibration = getgenv().FTF_Calibration or table.clone(defaultData)
for k, v in pairs(defaultData) do
    if getgenv().FTF_Calibration[k] == nil then getgenv().FTF_Calibration[k] = v end
end

local function canUseFile()
    return writefile and readfile and isfile
end

local function loadData()
    if getgenv().FTF_Calibration then return getgenv().FTF_Calibration end
    if canUseFile() and isfile(FILE_NAME) then
        local success, loaded = pcall(function()
            return HttpService:JSONDecode(readfile(FILE_NAME))
        end)
        if success and typeof(loaded) == "table" then
            for k,v in pairs(defaultData) do
                if loaded[k] == nil then loaded[k] = v end
            end
            return loaded
        end
    end
    return table.clone(defaultData)
end

local lastSavedJSON = ""
local function saveData(data)
    if not canUseFile() then return end
    local success, newJSON = pcall(function() return HttpService:JSONEncode(data) end)
    if not success or newJSON == lastSavedJSON then return end
    lastSavedJSON = newJSON
    pcall(function() writefile(FILE_NAME, newJSON) end)
    getgenv().FTF_Calibration = data
    if DoSave then pcall(DoSave) end
end

local data = loadData()
getgenv().FTF_Calibration = data
lastSavedJSON = HttpService:JSONEncode(data)
local filtro, blurEffect

local function destroyFilter()
    if filtro then filtro:Destroy() filtro = nil end
    if blurEffect then blurEffect:Destroy() blurEffect = nil end
    local old = Lighting:FindFirstChild("FiltroBranco")
    if old then old:Destroy() end
    local oldBlur = Lighting:FindFirstChild("BlurCalibration")
    if oldBlur then oldBlur:Destroy() end
end

local function getFilter()
    if not filtro or not filtro.Parent then
        filtro = Lighting:FindFirstChild("FiltroBranco")
        if not filtro then
            filtro = Instance.new("ColorCorrectionEffect")
            filtro.Name = "FiltroBranco"
            filtro.Parent = Lighting
        end
    end
    return filtro
end

local function getBlur()
    if not blurEffect or not blurEffect.Parent then
        blurEffect = Lighting:FindFirstChild("BlurCalibration")
        if not blurEffect then
            blurEffect = Instance.new("BlurEffect")
            blurEffect.Name = "BlurCalibration"
            blurEffect.Parent = Lighting
        end
    end
    return blurEffect
end

local function applyFilter()
    if not data.Enabled then destroyFilter() return end
    local filtro = getFilter()
    local r, g, b = data.Color[1], data.Color[2], data.Color[3]

    local temp = data.Temperature
    if temp > 0 then
        r = math.clamp(r + temp * 30, 0, 255)
        b = math.clamp(b - temp * 20, 0, 255)
    elseif temp < 0 then
        b = math.clamp(b - temp * 30, 0, 255)
        r = math.clamp(r + temp * 20, 0, 255)
    end

    filtro.TintColor = Color3.fromRGB(r, g, b)
    filtro.Brightness = data.Brightness + data.Exposure
    filtro.Contrast = data.Contrast
    filtro.Saturation = data.Saturation

    local blur = getBlur()
    blur.Size = math.clamp(data.Blur, 0, 24)
end

destroyFilter()

local holderCal = Instance.new("Frame", contentColor)
holderCal.Size = UDim2.new(1,0,0,28)
holderCal.BackgroundTransparency = 1

local labelCal = Instance.new("TextLabel", holderCal)
labelCal.Size = UDim2.new(1,-50,1,0)
labelCal.BackgroundTransparency = 1
labelCal.Text = "Enable Calibration"
labelCal.Font = Enum.Font.GothamBold
labelCal.TextSize = 13
labelCal.TextColor3 = Color3.fromRGB(235,235,235)
labelCal.TextXAlignment = Enum.TextXAlignment.Left

local btnCal = Instance.new("TextButton", holderCal)
btnCal.Size = UDim2.new(0,44,0,20)
btnCal.Position = UDim2.new(1,-44,0.5,-10)
btnCal.BackgroundColor3 = Color3.fromRGB(45,45,45)
btnCal.BackgroundTransparency = 1
btnCal.Text = ""
btnCal.BorderSizePixel = 0
Instance.new("UICorner", btnCal).CornerRadius = UDim.new(1,0)

local circleCal = Instance.new("Frame", btnCal)
circleCal.Size = UDim2.new(0,16,0,16)
circleCal.Position = UDim2.new(0,2,0.5,-8)
circleCal.BackgroundColor3 = Color3.fromRGB(255,255,255)
circleCal.BorderSizePixel = 0
Instance.new("UICorner", circleCal).CornerRadius = UDim.new(1,0)

local function SetCalState(state)
    data.Enabled = state
    getgenv().FTF_Calibration.Enabled = state
    if state then
        TweenService:Create(btnCal,TweenInfo.new(0.15),{BackgroundColor3 = Color3.fromRGB(65,65,65), BackgroundTransparency = 0.15}):Play()
        TweenService:Create(circleCal,TweenInfo.new(0.15),{Position = UDim2.new(1,-18,0.5,-8)}):Play()
        applyFilter()
    else
        TweenService:Create(btnCal,TweenInfo.new(0.15),{BackgroundColor3 = Color3.fromRGB(45,45,45), BackgroundTransparency = 0.25}):Play()
        TweenService:Create(circleCal,TweenInfo.new(0.15),{Position = UDim2.new(0,2,0.5,-8)}):Play()
        destroyFilter()
    end
end

if data.Enabled then
    btnCal.BackgroundColor3 = Color3.fromRGB(65,65,65)
    btnCal.BackgroundTransparency = 0.15
    circleCal.Position = UDim2.new(1,-18,0.5,-8)
end

btnCal.MouseButton1Click:Connect(function()
    SetCalState(not data.Enabled)
    saveData(data)
end)

CreateSlider(contentColor, "Brightness", -1, 1, data.Brightness, function(Value)
    data.Brightness = Value
    getgenv().FTF_Calibration.Brightness = Value
    if data.Enabled then applyFilter() end
    saveData(data)
end)

CreateSlider(contentColor, "Contrast", -1, 1, data.Contrast, function(Value)
    data.Contrast = Value
    getgenv().FTF_Calibration.Contrast = Value
    if data.Enabled then applyFilter() end
    saveData(data)
end)

CreateSlider(contentColor, "Saturation", -1, 1, data.Saturation, function(Value)
    data.Saturation = Value
    getgenv().FTF_Calibration.Saturation = Value
    if data.Enabled then applyFilter() end
    saveData(data)
end)

CreateSlider(contentColor, "Exposure", -1, 1, data.Exposure, function(Value)
    data.Exposure = Value
    getgenv().FTF_Calibration.Exposure = Value
    if data.Enabled then applyFilter() end
    saveData(data)
end)

CreateSlider(contentColor, "Temperature", -1, 1, data.Temperature, function(Value)
    data.Temperature = Value
    getgenv().FTF_Calibration.Temperature = Value
    if data.Enabled then applyFilter() end
    saveData(data)
end)

CreateSlider(contentColor, "Blur", 0, 24, data.Blur, function(Value)
    data.Blur = Value
    getgenv().FTF_Calibration.Blur = Value
    if data.Enabled then applyFilter() end
    saveData(data)
end)

local resetText = Instance.new("TextLabel", contentColor)
resetText.Size = UDim2.new(1, 0, 0, 28)
resetText.BackgroundTransparency = 1
resetText.Text = "Reset All"
resetText.TextColor3 = Color3.fromRGB(255, 255, 255)
resetText.Font = Enum.Font.GothamBold
resetText.TextSize = 13
resetText.TextXAlignment = Enum.TextXAlignment.Center

local resetBtn = Instance.new("TextButton", resetText)
resetBtn.Size = UDim2.new(1, 0, 1, 0)
resetBtn.BackgroundTransparency = 1
resetBtn.Text = ""

resetBtn.MouseEnter:Connect(function()
    TweenService:Create(resetText, TweenInfo.new(0.12), {TextColor3 = Color3.fromRGB(255,255,255)}):Play()
end)
resetBtn.MouseLeave:Connect(function()
    TweenService:Create(resetText, TweenInfo.new(0.12), {TextColor3 = Color3.fromRGB(200,200,200)}):Play()
end)

resetBtn.MouseButton1Click:Connect(function()
    TweenService:Create(resetText, TweenInfo.new(0.08), {TextColor3 = Color3.fromRGB(255,255,255)}):Play()
    task.wait(0.08)
    TweenService:Create(resetText, TweenInfo.new(0.08), {TextColor3 = Color3.fromRGB(200,200,200)}):Play()

    data.Brightness = defaultData.Brightness
    data.Contrast = defaultData.Contrast
    data.Saturation = defaultData.Saturation
    data.Exposure = defaultData.Exposure
    data.Temperature = defaultData.Temperature
    data.Blur = defaultData.Blur
    getgenv().FTF_Calibration = data

    resetSlider("Brightness", data.Brightness)
    task.wait(0.025)
    resetSlider("Contrast", data.Contrast)
    task.wait(0.025)
    resetSlider("Saturation", data.Saturation)
    task.wait(0.025)
    resetSlider("Exposure", data.Exposure)
    task.wait(0.025)
    resetSlider("Temperature", data.Temperature)
    task.wait(0.025)
    resetSlider("Blur", data.Blur)

    if data.Enabled then applyFilter() end
    saveData(data)
end)

getgenv().Eclipse_ApplyCalibration = function()
    local nd = getgenv().FTF_Calibration
    if not nd then return end
    data = nd
    getgenv().FTF_Calibration = nd
    pcall(function() resetSlider("Brightness", nd.Brightness or 0) end)
    pcall(function() resetSlider("Contrast", nd.Contrast or 0) end)
    pcall(function() resetSlider("Saturation", nd.Saturation or 0) end)
    pcall(function() resetSlider("Exposure", nd.Exposure or 0) end)
    pcall(function() resetSlider("Temperature", nd.Temperature or 0) end)
    pcall(function() resetSlider("Blur", nd.Blur or 0) end)
    SetCalState(nd.Enabled == true)
end

if data.Enabled then applyFilter() end

do
    local boxShader, contentShader = CreateGroupbox(rightColH, "Shaders")
    boxShader.BackgroundColor3 = Color3.fromRGB(0,0,0)
    boxShader.BackgroundTransparency = 1
    boxShader.BorderSizePixel = 0
    boxShader.Size = UDim2.new(1,0,0,0)
    boxShader.AutomaticSize = Enum.AutomaticSize.Y
    boxShader.ClipsDescendants = false
    Instance.new("UICorner", boxShader).CornerRadius = UDim.new(0,8)
    contentShader.ClipsDescendants = false
    contentShader.AutomaticSize = Enum.AutomaticSize.Y
    Instance.new("UIStroke", boxShader).Color = Color3.fromRGB(70,70,70)
    Instance.new("UIListLayout", contentShader).Padding = UDim.new(0, 6)
    Instance.new("UIPadding", contentShader).PaddingLeft = UDim.new(0, 10)
    Instance.new("UIPadding", contentShader).PaddingRight = UDim.new(0, 10)

    local L = game:GetService("Lighting")
    local R = game:GetService("RunService")
    local TweenService = game:GetService("TweenService")

    getgenv().FTF_Shaders = getgenv().FTF_Shaders or {
        Enabled = false,
        Current = "midday"
    }

    local shaderlight = {
        ["yfbghj"] = L.Ambient, ["tgvbyd"] = L.ClockTime, ["ghuybhuyhj"] = L.GeographicLatitude,
        ["khnbfth"] = L.Brightness, ["hgyghkg"] = L.ColorShift_Bottom, ["yfbhjku"] = L.ColorShift_Top,
        ["ygyyfgvhbjytrt"] = L.EnvironmentDiffuseScale, ["sdfcddc"] = L.EnvironmentSpecularScale,
        ["hgnujuu7thgr"] = L.GlobalShadows, ["hyhnngtf"] = L.OutdoorAmbient, ["hdfr7thgr"] = L.ExposureCompensation,
        ["fhnchvhfjsd"] = 0, ["ugtbbjhygt"] = 0, ["tfbghuugbnjhg"] = 0, ["fvrtccvghghj"] = Color3.fromRGB(255, 255, 255),
        ["jnfdhbnfcvh"] = 0.4, ["fvtyghj"] = 24, ["ygbhnj"] = 0.95, ["njnfg"] = 0, ["jdfkd"] = 0.1,
        ["fvgsdfg"] = 50, ["sdkvkflv"] = 10, ["hbjhd"] = 0.75, ["gyhgtg"] = 0, ["ygbhggv"] = 0,
        ["jghbjhgyfd"] = Color3.fromRGB(255, 255, 255), ["shdbsnjfc"] = 0, ["skdjfkdm"] = 0,
        ["sjdjncdjf"] = Color3.fromRGB(199, 199, 199), ["efjdjfk"] = Color3.fromRGB(106, 112, 125),
        ["sejfd"] = 0, ["jddfjsd"] = 0,
    }

    local backup = {
        ["ClockTime"] = L.ClockTime, ["Ambient"] = L.Ambient, ["Brightness"] = L.Brightness,
        ["ColorShift_Bottom"] = L.ColorShift_Bottom, ["ColorShift_Top"] = L.ColorShift_Top,
        ["EnvDiffuse"] = L.EnvironmentDiffuseScale, ["EnvSpecular"] = L.EnvironmentSpecularScale,
        ["Shadows"] = L.GlobalShadows, ["Outdoor"] = L.OutdoorAmbient, ["Exposure"] = L.ExposureCompensation,
        ["Lat"] = L.GeographicLatitude
    }

    local shaderWL = { ["dof"] = false, ["cor"] = true, ["sray"] = false, ["bl"] = true, ["blr"] = false, }

    local presets = {
        ["morning"] = { ["yfbghj"] = Color3.fromRGB(138, 138, 138), ["tgvbyd"] = 6.5, ["ghuybhuyhj"] = 41.7, ["khnbfth"] = 2, ["hgyghkg"] = Color3.fromRGB(0, 0, 0), ["yfbhjku"] = Color3.fromRGB(0, 0, 0), ["ygyyfgvhbjytrt"] = 0.25, ["sdfcddc"] = 0.25, ["hgnujuu7thgr"] = true, ["hyhnngtf"] = Color3.fromRGB(138, 138, 138), ["hdfr7thgr"] = 0.2, ["fhnchvhfjsd"] = 0.02, ["ugtbbjhygt"] = 0.1, ["tfbghuugbnjhg"] = -0.2, ["fvrtccvghghj"] = Color3.fromRGB(255, 255, 255), ["jnfdhbnfcvh"] = 0.8, ["fvtyghj"] = 24, ["ygbhnj"] = 0.8, ["njnfg"] = 0, ["jdfkd"] = 0.1, ["fvgsdfg"] = 50, ["sdkvkflv"] = 15, ["hbjhd"] = 0.75, ["gyhgtg"] = 0.4, ["ygbhggv"] = 0.3, ["jghbjhgyfd"] = Color3.fromRGB(255, 248, 231), ["shdbsnjfc"] = 0.31, ["skdjfkdm"] = 0.25, ["sjdjncdjf"] = Color3.fromRGB(199, 199, 199), ["efjdjfk"] = Color3.fromRGB(106, 112, 125), ["sejfd"] = 0.1, ["jddfjsd"] = 0, },
        ["midday"] = { ["yfbghj"] = Color3.fromRGB(138, 138, 138), ["tgvbyd"] = 14, ["ghuybhuyhj"] = 41.7, ["khnbfth"] = 2, ["hgyghkg"] = Color3.fromRGB(0, 0, 0), ["yfbhjku"] = Color3.fromRGB(0, 0, 0), ["ygyyfgvhbjytrt"] = 0.25, ["sdfcddc"] = 0.25, ["hgnujuu7thgr"] = true, ["hyhnngtf"] = Color3.fromRGB(138, 138, 138), ["hdfr7thgr"] = 0, ["fhnchvhfjsd"] = 0, ["ugtbbjhygt"] = 0.1, ["tfbghuugbnjhg"] = 0, ["fvrtccvghghj"] = Color3.fromRGB(255, 255, 255), ["jnfdhbnfcvh"] = 1, ["fvtyghj"] = 24, ["ygbhnj"] = 0.95, ["njnfg"] = 0, ["jdfkd"] = 0.1, ["fvgsdfg"] = 50, ["sdkvkflv"] = 10, ["hbjhd"] = 0.75, ["gyhgtg"] = 0.5, ["ygbhggv"] = 0.4, ["jghbjhgyfd"] = Color3.fromRGB(255, 255, 255), ["shdbsnjfc"] = 0.364, ["skdjfkdm"] = 0.25, ["sjdjncdjf"] = Color3.fromRGB(199, 199, 199), ["efjdjfk"] = Color3.fromRGB(106, 112, 125), ["sejfd"] = 0, ["jddfjsd"] = 0, },
        ["afternoon"] = { ["yfbghj"] = Color3.fromRGB(138, 138, 138), ["tgvbyd"] = 15.5, ["ghuybhuyhj"] = 41.7, ["khnbfth"] = 2, ["hgyghkg"] = Color3.fromRGB(0, 0, 0), ["yfbhjku"] = Color3.fromRGB(0, 0, 0), ["ygyyfgvhbjytrt"] = 0.25, ["sdfcddc"] = 0.25, ["hgnujuu7thgr"] = true, ["hyhnngtf"] = Color3.fromRGB(138, 138, 138), ["hdfr7thgr"] = 0.1, ["fhnchvhfjsd"] = 0.01, ["ugtbbjhygt"] = 0.15, ["tfbghuugbnjhg"] = -0.1, ["fvrtccvghghj"] = Color3.fromRGB(255, 252, 245), ["jnfdhbnfcvh"] = 0.9, ["fvtyghj"] = 24, ["ygbhnj"] = 0.85, ["njnfg"] = 0, ["jdfkd"] = 0.15, ["fvgsdfg"] = 50, ["sdkvkflv"] = 12, ["hbjhd"] = 0.75, ["gyhgtg"] = 0.45, ["ygbhggv"] = 0.35, ["jghbjhgyfd"] = Color3.fromRGB(255, 248, 231), ["shdbsnjfc"] = 0.32, ["skdjfkdm"] = 0.25, ["sjdjncdjf"] = Color3.fromRGB(199, 199, 199), ["efjdjfk"] = Color3.fromRGB(106, 112, 125), ["sejfd"] = 0.05, ["jddfjsd"] = 0, },
        ["evening"] = { ["yfbghj"] = Color3.fromRGB(150, 112, 90), ["tgvbyd"] = 17.5, ["ghuybhuyhj"] = 41.7, ["khnbfth"] = 2, ["hgyghkg"] = Color3.fromRGB(0, 0, 0), ["yfbhjku"] = Color3.fromRGB(255, 176, 131), ["ygyyfgvhbjytrt"] = 0.25, ["sdfcddc"] = 0.25, ["hgnujuu7thgr"] = true, ["hyhnngtf"] = Color3.fromRGB(150, 112, 90), ["hdfr7thgr"] = 0.25, ["fhnchvhfjsd"] = 0.05, ["ugtbbjhygt"] = 0.2, ["tfbghuugbnjhg"] = -0.3, ["fvrtccvghghj"] = Color3.fromRGB(255, 231, 207), ["jnfdhbnfcvh"] = 1.2, ["fvtyghj"] = 32, ["ygbhnj"] = 0.7, ["njnfg"] = 0, ["jdfkd"] = 0.2, ["fvgsdfg"] = 50, ["sdkvkflv"] = 15, ["hbjhd"] = 0.8, ["gyhgtg"] = 0.6, ["ygbhggv"] = 0.4, ["jghbjhgyfd"] = Color3.fromRGB(255, 207, 165), ["shdbsnjfc"] = 0.42, ["skdjfkdm"] = 0.3, ["sjdjncdjf"] = Color3.fromRGB(225, 180, 150), ["efjdjfk"] = Color3.fromRGB(255, 176, 131), ["sejfd"] = 0.3, ["jddfjsd"] = 0.1, },
        ["night"] = { ["yfbghj"] = Color3.fromRGB(85, 85, 127), ["tgvbyd"] = 0, ["ghuybhuyhj"] = 41.7, ["khnbfth"] = 1, ["hgyghkg"] = Color3.fromRGB(0, 0, 0), ["yfbhjku"] = Color3.fromRGB(0, 0, 0), ["ygyyfgvhbjytrt"] = 0.15, ["sdfcddc"] = 0.15, ["hgnujuu7thgr"] = true, ["hyhnngtf"] = Color3.fromRGB(85, 85, 127), ["hdfr7thgr"] = -0.2, ["fhnchvhfjsd"] = -0.1, ["ugtbbjhygt"] = 0.05, ["tfbghuugbnjhg"] = -0.5, ["fvrtccvghghj"] = Color3.fromRGB(200, 210, 255), ["jnfdhbnfcvh"] = 0.4, ["fvtyghj"] = 24, ["ygbhnj"] = 1, ["njnfg"] = 0, ["jdfkd"] = 0.1, ["fvgsdfg"] = 50, ["sdkvkflv"] = 10, ["hbjhd"] = 0.75, ["gyhgtg"] = 0.3, ["ygbhggv"] = 0.2, ["jghbjhgyfd"] = Color3.fromRGB(170, 180, 210), ["shdbsnjfc"] = 0.25, ["skdjfkdm"] = 0.2, ["sjdjncdjf"] = Color3.fromRGB(140, 150, 180), ["efjdjfk"] = Color3.fromRGB(85, 85, 127), ["sejfd"] = 0, ["jddfjsd"] = 0.2, },
        ["midnight"] = { ["yfbghj"] = Color3.fromRGB(60, 60, 90), ["tgvbyd"] = 0, ["ghuybhuyhj"] = 41.7, ["khnbfth"] = 0.5, ["hgyghkg"] = Color3.fromRGB(0, 0, 0), ["yfbhjku"] = Color3.fromRGB(0, 0, 0), ["ygyyfgvhbjytrt"] = 0.1, ["sdfcddc"] = 0.1, ["hgnujuu7thgr"] = true, ["hyhnngtf"] = Color3.fromRGB(60, 60, 90), ["hdfr7thgr"] = -0.3, ["fhnchvhfjsd"] = -0.15, ["ugtbbjhygt"] = 0, ["tfbghuugbnjhg"] = -0.6, ["fvrtccvghghj"] = Color3.fromRGB(180, 190, 230), ["jnfdhbnfcvh"] = 0.3, ["fvtyghj"] = 24, ["ygbhnj"] = 1, ["njnfg"] = 0, ["jdfkd"] = 0.05, ["fvgsdfg"] = 50, ["sdkvkflv"] = 8, ["hbjhd"] = 0.7, ["gyhgtg"] = 0.2, ["ygbhggv"] = 0.15, ["jghbjhgyfd"] = Color3.fromRGB(150, 160, 190), ["shdbsnjfc"] = 0.2, ["skdjfkdm"] = 0.15, ["sjdjncdjf"] = Color3.fromRGB(120, 130, 160), ["efjdjfk"] = Color3.fromRGB(60, 60, 90), ["sejfd"] = 0, ["jddfjsd"] = 0.3, }
    }

    local active = false
    local loop
    local dropdownBtn
    local dropdownHolder
    local shaderToggleSet = nil

    function update()
        if not active then return end
        L.Ambient = shaderlight["yfbghj"]
        L.ClockTime = shaderlight["tgvbyd"]
        L.GeographicLatitude = shaderlight["ghuybhuyhj"]
        L.Brightness = shaderlight["khnbfth"]
        L.ColorShift_Bottom = shaderlight["hgyghkg"]
        L.ColorShift_Top = shaderlight["yfbhjku"]
        L.EnvironmentDiffuseScale = shaderlight["ygyyfgvhbjytrt"]
        L.EnvironmentSpecularScale = shaderlight["sdfcddc"]
        L.GlobalShadows = shaderlight["hgnujuu7thgr"]
        L.OutdoorAmbient = shaderlight["hyhnngtf"]
        L.ExposureCompensation = shaderlight["hdfr7thgr"]
        L.FogEnd = 999

        local cc = L:FindFirstChildOfClass("ColorCorrectionEffect") or Instance.new("ColorCorrectionEffect", L)
        local bl = L:FindFirstChildOfClass("BloomEffect") or Instance.new("BloomEffect", L)
        local br = L:FindFirstChildOfClass("BlurEffect") or Instance.new("BlurEffect", L)
        local df = L:FindFirstChildOfClass("DepthOfFieldEffect") or Instance.new("DepthOfFieldEffect", L)
        local cl = L:FindFirstChildOfClass("Clouds") or Instance.new("Clouds", L)
        local at = L:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere", L)

        cc.Brightness = shaderlight["fhnchvhfjsd"]
        cc.Contrast = shaderlight["ugtbbjhygt"]
        cc.Saturation = shaderlight["tfbghuugbnjhg"]
        cc.TintColor = shaderlight["fvrtccvghghj"]
        cc.Enabled = shaderWL["cor"]

        bl.Intensity = shaderlight["jnfdhbnfcvh"]
        bl.Size = shaderlight["fvtyghj"]
        bl.Threshold = shaderlight["ygbhnj"]
        bl.Enabled = shaderWL["bl"]

        br.Size = shaderlight["njnfg"]
        br.Enabled = shaderWL["blr"]

        df.FarIntensity = shaderlight["jdfkd"]
        df.FocusDistance = shaderlight["fvgsdfg"]
        df.InFocusRadius = shaderlight["sdkvkflv"]
        df.NearIntensity = shaderlight["hbjhd"]
        df.Enabled = shaderWL["dof"]

        cl.Cover = shaderlight["gyhgtg"]
        cl.Density = shaderlight["ygbhggv"]
        cl.Color = shaderlight["jghbjhgyfd"]

        at.Density = shaderlight["shdbsnjfc"]
        at.Offset = shaderlight["skdjfkdm"]
        at.Color = shaderlight["sjdjncdjf"]
        at.Decay = shaderlight["efjdjfk"]
        at.Glare = shaderlight["sejfd"]
        at.Haze = shaderlight["jddfjsd"]
    end

    local function destroyShaders()
        if loop then loop:Disconnect() loop = nil end
        active = false
        L.ClockTime = backup.ClockTime
        L.Ambient = backup.Ambient
        L.Brightness = backup.Brightness
        L.ColorShift_Bottom = backup.ColorShift_Bottom
        L.ColorShift_Top = backup.ColorShift_Top
        L.EnvironmentDiffuseScale = backup.EnvDiffuse
        L.EnvironmentSpecularScale = backup.EnvSpecular
        L.GlobalShadows = backup.Shadows
        L.OutdoorAmbient = backup.Outdoor
        L.ExposureCompensation = backup.Exposure
        L.GeographicLatitude = backup.Lat
    end

    local function ApplyPreset(name)
        if not presets[name] then return end
        for k, v in pairs(presets[name]) do
            shaderlight[k] = v
        end
        getgenv().FTF_Shaders.Current = name
        if dropdownBtn then
            dropdownBtn.Text = "Preset: "..name:sub(1,1):upper()..name:sub(2)
        end
        if active then update() end
    end

    local function CreateToggle(parent, text, default, callback)
        local toggleFrame = Instance.new("Frame", parent)
        toggleFrame.Size = UDim2.new(1, 0, 0, 22)
        toggleFrame.BackgroundTransparency = 1

        local label = Instance.new("TextLabel", toggleFrame)
        label.Size = UDim2.new(1, -50, 1, 0)
        label.BackgroundTransparency = 1
        label.Text = text
        label.Font = Enum.Font.GothamBold
        label.TextSize = 13
        label.TextColor3 = Color3.fromRGB(180, 180, 180)
        label.TextXAlignment = Enum.TextXAlignment.Left

        local toggle = Instance.new("TextButton", toggleFrame)
        toggle.Size = UDim2.new(0, 38, 0, 17)
        toggle.Position = UDim2.new(1, -40, 0.5, -9)
        toggle.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        toggle.BackgroundTransparency = default and 0 or 1
        toggle.Text = ""
        toggle.AutoButtonColor = false
        Instance.new("UICorner", toggle).CornerRadius = UDim.new(1, 0)

        local stroke = Instance.new("UIStroke", toggle)
        stroke.Color = default and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(100, 100, 100)
        stroke.Thickness = 1.5

        local circle = Instance.new("Frame", toggle)
        circle.Size = UDim2.new(0, 14, 0, 14)
        circle.Position = default and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7)
        circle.BackgroundColor3 = default and Color3.fromRGB(30, 30, 30) or Color3.fromRGB(220, 220, 220)
        circle.BorderSizePixel = 0
        Instance.new("UICorner", circle).CornerRadius = UDim.new(1, 0)

        local enabled = default

        local function SetState(state, fromLoad)
            enabled = state
            TweenService:Create(circle, TweenInfo.new(0.15, Enum.EasingStyle.Quad), {
                Position = enabled and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7),
                BackgroundColor3 = enabled and Color3.fromRGB(30, 30, 30) or Color3.fromRGB(220, 220, 220)
            }):Play()
            TweenService:Create(toggle, TweenInfo.new(0.15), {
                BackgroundTransparency = enabled and 0 or 1
            }):Play()
            TweenService:Create(stroke, TweenInfo.new(0.15), {
                Color = enabled and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(100, 100, 100)
            }):Play()
            if callback then callback(enabled) end
        end

        toggle.MouseButton1Click:Connect(function()
            SetState(not enabled, false)
            if DoSave then pcall(DoSave) end
        end)
        return toggleFrame, SetState
    end

    local function CreateDropdown(parent, label, list, default, callback)
        dropdownHolder = Instance.new("Frame", parent)
        dropdownHolder.Size = UDim2.new(1,0,0,26)
        dropdownHolder.BackgroundTransparency = 1
        dropdownHolder.ZIndex = 10

        dropdownBtn = Instance.new("TextButton", dropdownHolder)
        dropdownBtn.Size = UDim2.new(1,0,0,26)
        dropdownBtn.BackgroundColor3 = Color3.fromRGB(0,0,0)
        dropdownBtn.BackgroundTransparency = 1
        dropdownBtn.Text = label.. ": ".. default:sub(1,1):upper()..default:sub(2)
        dropdownBtn.Font = Enum.Font.GothamBold
        dropdownBtn.TextSize = 13
        dropdownBtn.TextColor3 = Color3.fromRGB(180,180,180)
        dropdownBtn.TextXAlignment = Enum.TextXAlignment.Left
        dropdownBtn.ZIndex = 11
        Instance.new("UICorner", dropdownBtn).CornerRadius = UDim.new(0,4)
        Instance.new("UIStroke", dropdownBtn).Color = Color3.fromRGB(40,40,40)

        local arrow = Instance.new("TextLabel", dropdownBtn)
        arrow.Size = UDim2.new(0,20,1,0)
        arrow.Position = UDim2.new(1,-25,0,0)
        arrow.BackgroundTransparency = 1
        arrow.Text = "▼"
        arrow.Font = Enum.Font.GothamBold
        arrow.TextSize = 10
        arrow.TextColor3 = Color3.fromRGB(150,150,150)
        arrow.ZIndex = 12

        local scrollFrame = Instance.new("Frame", dropdownHolder)
        scrollFrame.Size = UDim2.new(1,0,0,0)
        scrollFrame.Position = UDim2.new(0,0,0,28)
        scrollFrame.BackgroundColor3 = Color3.fromRGB(0,0,0)
        scrollFrame.BackgroundTransparency = 0.2
        scrollFrame.BorderSizePixel = 0
        scrollFrame.ZIndex = 50
        scrollFrame.ClipsDescendants = true
        Instance.new("UICorner", scrollFrame).CornerRadius = UDim.new(0,4)
        Instance.new("UIStroke", scrollFrame).Color = Color3.fromRGB(40,40,40)

        local layout = Instance.new("UIListLayout", scrollFrame)

        local open = false
        local itemHeight = 24

        local function closeDropdown()
            open = false
            arrow.Text = "▼"
            TweenService:Create(scrollFrame, TweenInfo.new(0.15), {Size = UDim2.new(1,0,0,0)}):Play()
            TweenService:Create(dropdownHolder, TweenInfo.new(0.15), {Size = UDim2.new(1,0,0,26)}):Play()
            dropdownBtn.Text = label.. ": ".. getgenv().FTF_Shaders.Current:sub(1,1):upper()..getgenv().FTF_Shaders.Current:sub(2)
        end

        for i, v in ipairs(list) do
            local item = Instance.new("TextButton", scrollFrame)
            item.Size = UDim2.new(1,0,0,itemHeight)
            item.Text = v:sub(1,1):upper()..v:sub(2)
            item.BackgroundTransparency = 1
            item.TextColor3 = Color3.fromRGB(255,255,255)
            item.Font = Enum.Font.Gotham
            item.TextSize = 13
            item.BorderSizePixel = 0
            item.ZIndex = 51
            item.TextXAlignment = Enum.TextXAlignment.Center

            if i < #list then
                local line = Instance.new("Frame", item)
                line.Size = UDim2.new(1,-20,0,1)
                line.Position = UDim2.new(0,10,1,-1)
                line.BackgroundColor3 = Color3.fromRGB(35,35,35)
                line.BorderSizePixel = 0
                line.ZIndex = 52
            end

            item.MouseButton1Click:Connect(function()
                ApplyPreset(v)
                callback(v)
                closeDropdown()
                if DoSave then pcall(DoSave) end
            end)
        end

        dropdownBtn.MouseButton1Click:Connect(function()
            open = not open
            arrow.Text = open and "▲" or "▼"
            local dropdownHeight = #list * itemHeight
            if open then
                TweenService:Create(scrollFrame, TweenInfo.new(0.15), {Size = UDim2.new(1,0,0,dropdownHeight)}):Play()
                TweenService:Create(dropdownHolder, TweenInfo.new(0.15), {Size = UDim2.new(1,0,0,28 + dropdownHeight)}):Play()
            else
                closeDropdown()
            end
        end)
        return dropdownHolder
    end

    local _, setShaderToggle = CreateToggle(contentShader, "Enable Shaders", getgenv().FTF_Shaders.Enabled, function(state)
        getgenv().FTF_Shaders.Enabled = state
        if state then
            active = true
            if loop then loop:Disconnect() end
            loop = R.Heartbeat:Connect(update)
            ApplyPreset(getgenv().FTF_Shaders.Current)
        else
            destroyShaders()
        end
    end)
    shaderToggleSet = setShaderToggle

    local presetList = {"morning", "midday", "afternoon", "evening", "night", "midnight"}
    CreateDropdown(contentShader, "Preset", presetList, getgenv().FTF_Shaders.Current, function(value)
        ApplyPreset(value)
    end)

    local holderReset = Instance.new("Frame", contentShader)
    holderReset.Size = UDim2.new(1,0,0,26)
    holderReset.BackgroundTransparency = 1

    local btnReset = Instance.new("TextButton", holderReset)
    btnReset.Size = UDim2.new(1,0,0,26)
    btnReset.BackgroundTransparency = 1
    btnReset.Text = "Reset Shaders"
    btnReset.TextColor3 = Color3.fromRGB(235, 235, 235)
    btnReset.Font = Enum.Font.GothamBold
    btnReset.TextSize = 12
    btnReset.BorderSizePixel = 0
    btnReset.TextXAlignment = Enum.TextXAlignment.Left

    btnReset.MouseButton1Click:Connect(function()
        TweenService:Create(btnReset, TweenInfo.new(0.1), {TextColor3 = Color3.fromRGB(255, 80, 80)}):Play()
        task.wait(0.15)
        TweenService:Create(btnReset, TweenInfo.new(0.2), {TextColor3 = Color3.fromRGB(235, 235, 235)}):Play()

        getgenv().FTF_Shaders.Current = "midday"
        getgenv().FTF_Shaders.Enabled = false
        if shaderToggleSet then shaderToggleSet(false, false) end
        dropdownBtn.Text = "Preset: Midday"
        ApplyPreset("midday")
        destroyShaders()
        if DoSave then pcall(DoSave) end
    end)

    getgenv().Eclipse_ApplyShaders = function()
        local s = getgenv().FTF_Shaders
        if not s then return end
        ApplyPreset(s.Current or "midday")
        if shaderToggleSet then
            pcall(shaderToggleSet, s.Enabled == true, true)
        else
            if s.Enabled then
                active = true
                if loop then loop:Disconnect() end
                loop = R.Heartbeat:Connect(update)
            else
                destroyShaders()
            end
        end
    end

    if getgenv().FTF_Shaders.Enabled then
        task.spawn(function()
            task.wait(0.5)
            pcall(getgenv().Eclipse_ApplyShaders)
        end)
    end
end

local boxFog, contentFog = CreateGroupbox(rightColH, "Fog Settings")
boxFog.BackgroundColor3 = Color3.fromRGB(0,0,0)
boxFog.BackgroundTransparency = 1
boxFog.BorderSizePixel = 0
boxFog.Size = UDim2.new(1,0,0,0)
boxFog.AutomaticSize = Enum.AutomaticSize.Y
boxFog.ClipsDescendants = false
Instance.new("UICorner", boxFog).CornerRadius = UDim.new(0,8)
contentFog.ClipsDescendants = false
contentFog.AutomaticSize = Enum.AutomaticSize.Y
contentFog.ZIndex = 5
Instance.new("UIStroke", boxFog).Color = Color3.fromRGB(70,70,70)
Instance.new("UIPadding", contentFog).PaddingLeft = UDim.new(0, 10)
Instance.new("UIPadding", contentFog).PaddingRight = UDim.new(0, 10)
for _, o in pairs(contentFog:GetDescendants()) do
    if o:IsA("UIListLayout") then o.SortOrder = Enum.SortOrder.LayoutOrder o.Padding = UDim.new(0, 8) end
end
local contentLayoutFog = contentFog:FindFirstChildOfClass("UIListLayout")
if contentLayoutFog then contentLayoutFog.Padding = UDim.new(0, 8) contentLayoutFog.SortOrder = Enum.SortOrder.LayoutOrder end

local UIS = game:GetService("UserInputService")
if getgenv().Fog_Active == nil then getgenv().Fog_Active = nil end
if getgenv().Fog_FlashEnabled == nil then getgenv().Fog_FlashEnabled = false end
if getgenv().Fog_Brightness == nil then getgenv().Fog_Brightness = 5 end
if getgenv().Fog_Color == nil then getgenv().Fog_Color = Color3.fromRGB(0,0,0) end

local FlashEnabled = getgenv().Fog_FlashEnabled
local Brightness2 = getgenv().Fog_Brightness

local function UpdateFlashlight(state)
    local char = LocalPlayer.Character
    if not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    local light = hrp:FindFirstChild("Light")
    if state then
        if not light then
            light = Instance.new("PointLight")
            light.Name = "Light"
            light.Range = 120
            light.Shadows = false
            light.Parent = hrp
        end
        light.Brightness = Brightness2
    else
        if light then light:Destroy() end
    end
end

local Lighting = game:GetService("Lighting")
local Atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
local Sky = Lighting:FindFirstChildOfClass("Sky")
local FogMode = "Default"
local FogConnection = nil
local FogEnabled = false
local Active = getgenv().Fog_Active
local FogColor = getgenv().Fog_Color

local OriginalFog = {
    Color = Atmosphere and Atmosphere.Color or Color3.fromRGB(192,192,192),
    Haze = Atmosphere and Atmosphere.Haze or 0,
    Glare = Atmosphere and Atmosphere.Glare or 0,
    Decay = Atmosphere and Atmosphere.Decay or Color3.fromRGB(0,0,0),
    Density = Atmosphere and Atmosphere.Density or 0,
    MoonSize = Sky and Sky.MoonAngularSize or 10,
    Stars = Sky and Sky.StarCount or 1000
}

local function RefreshLighting()
    Atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
    Sky = Lighting:FindFirstChildOfClass("Sky")
end

local presets = {
    ["Default"] = function()
        if not Atmosphere or not Sky then return end
        pcall(function()
            Atmosphere.Color = OriginalFog.Color
            Atmosphere.Haze = OriginalFog.Haze
            Atmosphere.Glare = OriginalFog.Glare
            Atmosphere.Decay = OriginalFog.Decay
            Atmosphere.Density = OriginalFog.Density
            Sky.MoonAngularSize = OriginalFog.MoonSize
            Sky.StarCount = OriginalFog.Stars
        end)
    end,
    ["Black Fog"] = function()
        if not Atmosphere or not Sky then return end
        pcall(function()
            Atmosphere.Color = Color3.fromRGB(0,0,0) Atmosphere.Haze = 2.46 Atmosphere.Density = 0.76 Atmosphere.Glare = 0 Atmosphere.Decay = Color3.fromRGB(0,0,0) Sky.MoonAngularSize = 10 Sky.StarCount = 0
        end)
    end,
    ["Gray Fog"] = function()
        if not Atmosphere or not Sky then return end
        pcall(function()
            Atmosphere.Color = Color3.fromRGB(128,128,128) Atmosphere.Haze = 2 Atmosphere.Density = 0.55 Atmosphere.Glare = 0 Atmosphere.Decay = Color3.fromRGB(100,100,100) Sky.MoonAngularSize = 10 Sky.StarCount = 0
        end)
    end,
    ["No Fog"] = function()
        if not Atmosphere or not Sky then return end
        pcall(function()
            Atmosphere.Color = Color3.fromRGB(0,0,0)
            Atmosphere.Glare = 0
            Atmosphere.Haze = 0
            Atmosphere.Decay = Color3.fromRGB(0,0,0)
            Atmosphere.Density = 0
            Sky.MoonAngularSize = 10
            Sky.StarCount = 0
        end)
    end,
    ["Custom"] = function()
        if not Atmosphere or not Sky then return end
        pcall(function()
            local r, g, b = FogColor.R, FogColor.G, FogColor.B
            Atmosphere.Color = FogColor
            Atmosphere.Haze = 1.7
            Atmosphere.Density = 0.6
            Atmosphere.Glare = 0
            Atmosphere.Decay = Color3.new(r * 0.4, g * 0.4, b * 0.4)
            Sky.MoonAngularSize = 10
            Sky.StarCount = 0
        end)
    end,
}

local function ApplyMode()
    RefreshLighting()
    if not Atmosphere or not Sky or not FogEnabled then return end
    if presets[FogMode] then presets[FogMode]() end
end

local function StartFog()
    FogEnabled = true
    RefreshLighting()
    if not Atmosphere or not Sky then return end
    ApplyMode()
    if FogConnection then FogConnection:Disconnect() FogConnection = nil end
    local lastUpdate = 0
    FogConnection = RunService.RenderStepped:Connect(function()
        if not FogEnabled then return end
        if tick() - lastUpdate >= 6 then
            lastUpdate = tick()
            ApplyMode()
        end
    end)
end

local function StopFog()
    FogEnabled = false
    if FogConnection then FogConnection:Disconnect() FogConnection = nil end
    FogMode = "Default"
    RefreshLighting()
    if Atmosphere and Sky then presets["Default"]() end
end

local flashValueLabel = nil
local flashFill = nil
local applyingFog = false

local function SetToggleByKey(key, state)
    local fn = getgenv().Eclipse_ToggleRegistry and getgenv().Eclipse_ToggleRegistry[key]
    if fn then fn(state, false, true) end
end

local function TurnOffAll(save)
    Active = nil
    getgenv().Fog_Active = nil
    SetToggleByKey("Toggle_Black_Fog", false)
    SetToggleByKey("Toggle_Gray_Fog", false)
    SetToggleByKey("Toggle_No_Fog", false)
    SetToggleByKey("Toggle_Enable_Fog_Mode", false)
    StopFog()
    if save ~= false and DoSave then pcall(DoSave) end
end

local function SetFogMode(mode, fromToggle)
    if applyingFog then return end
    applyingFog = true
    if Active == mode then
        TurnOffAll()
        applyingFog = false
        return
    end
    Active = mode
    getgenv().Fog_Active = mode
    SetToggleByKey("Toggle_Black_Fog", mode == "Black")
    SetToggleByKey("Toggle_Gray_Fog", mode == "Gray")
    SetToggleByKey("Toggle_No_Fog", mode == "NoFog")
    SetToggleByKey("Toggle_Enable_Fog_Mode", mode == "Enable")

    if mode == "Black" then FogMode = "Black Fog"
    elseif mode == "Gray" then FogMode = "Gray Fog"
    elseif mode == "NoFog" then FogMode = "No Fog"
    elseif mode == "Enable" then FogMode = "Custom" end
    StartFog()
    if DoSave then pcall(DoSave) end
    applyingFog = false
end

CreateToggle(contentFog, "Black Fog", Active == "Black", function(state)
    if state then SetFogMode("Black") else if Active == "Black" then TurnOffAll() end end
end)
CreateToggle(contentFog, "Gray Fog", Active == "Gray", function(state)
    if state then SetFogMode("Gray") else if Active == "Gray" then TurnOffAll() end end
end)
CreateToggle(contentFog, "No Fog", Active == "NoFog", function(state)
    if state then SetFogMode("NoFog") else if Active == "NoFog" then TurnOffAll() end end
end)
CreateToggle(contentFog, "Enable Fog Mode", Active == "Enable", function(state)
    if state then SetFogMode("Enable") else if Active == "Enable" then TurnOffAll() end end
end)

CreateToggle(contentFog, "Flashlight", FlashEnabled, function(state)
    FlashEnabled = state
    getgenv().Fog_FlashEnabled = state
    UpdateFlashlight(state)
    if DoSave then pcall(DoSave) end
end)

local function CreateFogColorPicker(parent, name, defaultColor, onChange, order)
    local h, s, v = defaultColor:ToHSV()
    local holder = Instance.new("Frame")
    holder.Name = name .. "_Holder"
    holder.BackgroundTransparency = 1
    holder.Size = UDim2.new(1, 0, 0, 0)
    holder.AutomaticSize = Enum.AutomaticSize.Y
    holder.ClipsDescendants = false
    holder.LayoutOrder = order or 0
    holder.ZIndex = 5
    holder.Parent = parent
    local holderLayout = Instance.new("UIListLayout", holder)
    holderLayout.FillDirection = Enum.FillDirection.Vertical
    holderLayout.Padding = UDim.new(0, 6)
    holderLayout.SortOrder = Enum.SortOrder.LayoutOrder

    local row = Instance.new("Frame")
    row.Name = name
    row.BackgroundTransparency = 1
    row.Size = UDim2.new(1, 0, 0, 28)
    row.LayoutOrder = 1
    row.Parent = holder

    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Size = UDim2.new(1, -40, 1, 0)
    label.Font = Enum.Font.GothamBold
    label.TextSize = 13
    label.TextColor3 = Color3.fromRGB(180, 180, 180)
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Text = name
    label.Parent = row

    local preview = Instance.new("TextButton")
    preview.BackgroundColor3 = defaultColor
    preview.Size = UDim2.new(0, 26, 0, 22)
    preview.Position = UDim2.new(1, -26, 0, 3)
    preview.Text = ""
    preview.AutoButtonColor = false
    preview.ZIndex = 5
    preview.Parent = row
    Instance.new("UICorner", preview).CornerRadius = UDim.new(0, 4)
    Instance.new("UIStroke", preview).Color = Color3.fromRGB(70, 70, 70)

    local picker = Instance.new("Frame")
    picker.Name = "Picker"
    picker.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
    picker.Size = UDim2.new(1, 0, 0, 130)
    picker.Visible = false
    picker.LayoutOrder = 2
    picker.ZIndex = 5
    picker.Parent = holder
    Instance.new("UICorner", picker).CornerRadius = UDim.new(0, 8)
    Instance.new("UIStroke", picker).Color = Color3.fromRGB(70, 70, 70)

    local svBox = Instance.new("ImageButton")
    svBox.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
    svBox.Position = UDim2.new(0, 10, 0, 10)
    svBox.Size = UDim2.new(1, -42, 0, 110)
    svBox.AutoButtonColor = false
    svBox.Parent = picker
    Instance.new("UICorner", svBox).CornerRadius = UDim.new(0, 6)

    local whiteOverlay = Instance.new("Frame")
    whiteOverlay.BackgroundColor3 = Color3.new(1, 1, 1)
    whiteOverlay.BorderSizePixel = 0
    whiteOverlay.Size = UDim2.new(1, 0, 1, 0)
    whiteOverlay.ZIndex = 7
    whiteOverlay.Active = false
    whiteOverlay.Parent = svBox
    Instance.new("UICorner", whiteOverlay).CornerRadius = UDim.new(0, 6)
    local satGrad = Instance.new("UIGradient")
    satGrad.Rotation = 0
    satGrad.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(1, 1, 1))
    satGrad.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1)})
    satGrad.Parent = whiteOverlay

    local valFrame = Instance.new("Frame")
    valFrame.BackgroundColor3 = Color3.new(0, 0, 0)
    valFrame.BorderSizePixel = 0
    valFrame.Size = UDim2.new(1, 0, 1, 0)
    valFrame.ZIndex = 8
    valFrame.Active = false
    valFrame.Parent = svBox
    Instance.new("UICorner", valFrame).CornerRadius = UDim.new(0, 6)
    local valGrad = Instance.new("UIGradient")
    valGrad.Rotation = 90
    valGrad.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0)})
    valGrad.Parent = valFrame

    local svCursor = Instance.new("Frame")
    svCursor.Size = UDim2.new(0, 14, 0, 14)
    svCursor.BackgroundTransparency = 1
    svCursor.ZIndex = 9
    svCursor.Parent = svBox
    local svInner = Instance.new("Frame")
    svInner.Size = UDim2.new(1, -4, 1, -4)
    svInner.Position = UDim2.new(0, 2, 0, 2)
    svInner.BackgroundTransparency = 1
    svInner.Parent = svCursor
    Instance.new("UICorner", svInner).CornerRadius = UDim.new(1, 0)
    local svStroke = Instance.new("UIStroke", svInner)
    svStroke.Color = Color3.fromRGB(255, 255, 255)
    svStroke.Thickness = 2

    local hueBar = Instance.new("ImageButton")
    hueBar.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    hueBar.Position = UDim2.new(1, -22, 0, 10)
    hueBar.Size = UDim2.new(0, 12, 0, 110)
    hueBar.AutoButtonColor = false
    hueBar.Parent = picker
    Instance.new("UICorner", hueBar).CornerRadius = UDim.new(1, 0)
    local hueGrad = Instance.new("UIGradient")
    hueGrad.Rotation = 90
    hueGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromHSV(0, 1, 1)),
        ColorSequenceKeypoint.new(0.16, Color3.fromHSV(0.16, 1, 1)),
        ColorSequenceKeypoint.new(0.33, Color3.fromHSV(0.33, 1, 1)),
        ColorSequenceKeypoint.new(0.5, Color3.fromHSV(0.5, 1, 1)),
        ColorSequenceKeypoint.new(0.66, Color3.fromHSV(0.66, 1, 1)),
        ColorSequenceKeypoint.new(0.83, Color3.fromHSV(0.83, 1, 1)),
        ColorSequenceKeypoint.new(1, Color3.fromHSV(1, 1, 1)),
    })
    hueGrad.Parent = hueBar

    local hueCursor = Instance.new("Frame")
    hueCursor.AnchorPoint = Vector2.new(0, 0.5)
    hueCursor.Size = UDim2.new(1, 6, 0, 6)
    hueCursor.Position = UDim2.new(0, -3, 0, 0)
    hueCursor.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    hueCursor.BorderSizePixel = 0
    hueCursor.ZIndex = 10
    hueCursor.Active = false
    hueCursor.Parent = hueBar
    Instance.new("UICorner", hueCursor).CornerRadius = UDim.new(0, 2)
    Instance.new("UIStroke", hueCursor).Color = Color3.fromRGB(0, 0, 0)

    local function updateVisual()
        local color = Color3.fromHSV(h, s, v)
        preview.BackgroundColor3 = color
        svBox.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
        svCursor.Position = UDim2.new(s, -7, 1 - v, -7)
        hueCursor.Position = UDim2.new(0, -4, math.clamp(h, 0.03, 0.97), 0)
        if onChange then onChange(color) end
    end

    local draggingSV = false
    local draggingHue = false

    local function updateSV(input)
        local pos = svBox.AbsolutePosition
        local size = svBox.AbsoluteSize
        s = math.clamp((input.Position.X - pos.X) / size.X, 0, 1)
        v = 1 - math.clamp((input.Position.Y - pos.Y) / size.Y, 0, 1)
        updateVisual()
    end
    local function updateHue(input)
        local pos = hueBar.AbsolutePosition
        local size = hueBar.AbsoluteSize
        h = math.clamp((input.Position.Y - pos.Y) / size.Y, 0, 1)
        updateVisual()
    end

    svBox.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then draggingSV = true updateSV(input) end
    end)
    hueBar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then draggingHue = true updateHue(input) end
    end)
    UIS.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            if draggingSV then updateSV(input) end
            if draggingHue then updateHue(input) end
        end
    end)
    UIS.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then draggingSV = false draggingHue = false end
    end)
    preview.MouseButton1Click:Connect(function()
        picker.Visible = not picker.Visible
    end)
    updateVisual()
end

CreateFogColorPicker(contentFog, "Fog Color", FogColor, function(c)
    FogColor = c
    getgenv().Fog_Color = c
    if FogEnabled and FogMode == "Custom" then ApplyMode() end
    if DoSave then pcall(DoSave) end
end, 5)

do
    local holder = Instance.new("Frame", contentFog)
    holder.Name = "FlashlightIntensityHolder"
    holder.Size = UDim2.new(1, 0, 0, 40)
    holder.BackgroundTransparency = 1
    holder.ZIndex = 5
    holder.LayoutOrder = 7
    local label = Instance.new("TextLabel", holder)
    label.Size = UDim2.new(1, -50, 0, 20)
    label.Position = UDim2.new(0, 0, 0, 5)
    label.BackgroundTransparency = 1
    label.Text = "Flashlight Intensity"
    label.Font = Enum.Font.GothamBold
    label.TextSize = 13
    label.TextColor3 = Color3.fromRGB(235, 235, 235)
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.ZIndex = 5
    local valueLabel = Instance.new("TextLabel", holder)
    flashValueLabel = valueLabel
    valueLabel.Size = UDim2.new(0, 40, 0, 20)
    valueLabel.Position = UDim2.new(1, -40, 0, 5)
    valueLabel.BackgroundTransparency = 1
    valueLabel.Text = string.format("%.2f", Brightness2)
    valueLabel.Font = Enum.Font.GothamBold
    valueLabel.TextSize = 13
    valueLabel.TextColor3 = Color3.fromRGB(235, 235, 235)
    valueLabel.TextXAlignment = Enum.TextXAlignment.Right
    valueLabel.ZIndex = 5
    local bar = Instance.new("TextButton", holder)
    bar.Size = UDim2.new(1, 0, 0, 5)
    bar.Position = UDim2.new(0, 0, 0, 28)
    bar.BackgroundColor3 = Color3.fromRGB(50, 50, 55)
    bar.BorderSizePixel = 0
    bar.Text = ""
    bar.AutoButtonColor = false
    bar.ZIndex = 5
    Instance.new("UICorner", bar).CornerRadius = UDim.new(0, 3)
    local fill = Instance.new("Frame", bar)
    flashFill = fill
    fill.Size = UDim2.new((Brightness2 - 1) / (10 - 1), 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    fill.BorderSizePixel = 0
    fill.ZIndex = 6
    Instance.new("UICorner", fill).CornerRadius = UDim.new(0, 3)
    local dragging = false
    local function update(inputX)
        local scale = math.clamp((inputX - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
        local value = 1 + (10 - 1) * scale
        value = math.floor(value * 100 + 0.5) / 100
        TweenService:Create(fill, TweenInfo.new(0.08), {Size = UDim2.new(scale, 0, 1, 0)}):Play()
        valueLabel.Text = string.format("%.2f", value)
        Brightness2 = value
        getgenv().Fog_Brightness = value
        if FlashEnabled then UpdateFlashlight(true) end
        if DoSave then pcall(DoSave) end
    end
    bar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = true update(input.Position.X) end
    end)
    UIS.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then update(input.Position.X) end
    end)
    UIS.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = false end
    end)
end

local function ApplyFogState()
    Active = getgenv().Fog_Active
    FlashEnabled = getgenv().Fog_FlashEnabled
    Brightness2 = getgenv().Fog_Brightness
    FogColor = getgenv().Fog_Color

    SetToggleByKey("Toggle_Black_Fog", Active == "Black")
    SetToggleByKey("Toggle_Gray_Fog", Active == "Gray")
    SetToggleByKey("Toggle_No_Fog", Active == "NoFog")
    SetToggleByKey("Toggle_Enable_Fog_Mode", Active == "Enable")
    SetToggleByKey("Toggle_Flashlight", FlashEnabled)

    if Active == "Black" then FogMode = "Black Fog" StartFog()
    elseif Active == "Gray" then FogMode = "Gray Fog" StartFog()
    elseif Active == "NoFog" then FogMode = "No Fog" StartFog()
    elseif Active == "Enable" then FogMode = "Custom" StartFog()
    else StopFog() end

    UpdateFlashlight(FlashEnabled)
    if flashValueLabel then flashValueLabel.Text = string.format("%.2f", Brightness2) end
    if flashFill then flashFill.Size = UDim2.new((Brightness2 - 1) / 9, 0, 1, 0) end
end
getgenv().Eclipse_ApplyFog = ApplyFogState

LocalPlayer.CharacterAdded:Connect(function()
    task.wait(1)
    if FlashEnabled then UpdateFlashlight(true) end
end)

task.spawn(function()
    task.wait(0.5)
    pcall(ApplyFogState)
end)
end

do
    local settingsPageH = pages["Auto Farm"]
    local Players = game:GetService("Players")
    local LocalPlayer = Players.LocalPlayer
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local RunService = game:GetService("RunService")
    local VirtualUser = game:GetService("VirtualUser")
    local StarterGui = game:GetService("StarterGui")
    local TeleportService = game:GetService("TeleportService")
    local TweenService = game:GetService("TweenService")
    local UserInputService = game:GetService("UserInputService")
    local Remote = ReplicatedStorage:WaitForChild("RemoteEvent", 2)

    for _,v in pairs(settingsPageH:GetChildren()) do
        if v:IsA("Frame") or v:IsA("ScrollingFrame") then
            pcall(function() v:Destroy() end)
        end
    end

    if getgenv().NexFarm and getgenv().NexFarm.Threads then
        for _,t in pairs(getgenv().NexFarm.Threads) do
            pcall(function()
                if typeof(t) == "RBXScriptConnection" then t:Disconnect() else task.cancel(t) end
            end)
        end
    end
    getgenv().NexFarm = { Threads = {} }
    local Farm = getgenv().NexFarm
    Farm.EnableAutoFarm = false
    Farm.AutoWinSurvivorTP = false
    Farm.AutoWinSurvivorFly = false
    Farm.AutoWinBeast = false
    Farm.AutoSaveSilent = false
    Farm.AutoSaveTP = false
    Farm.AntiAFK = false
    Farm.BeastProtection = false
    Farm.AutoHideHack = false
    Farm.WaitForExitBeast = false
    Farm.AutoRejoin = false
    Farm.ModeratorAlert = false
    Farm.FlySpeed = 22
    Farm.FlyBV = nil
    Farm.FlyBG = nil
    Farm.SafePlatform = nil
    getgenv().AutoHelpSilent = false

    getgenv()["Toggle_Enable_Auto_Farm"] = false
    getgenv()["Toggle_Auto_Win_Survivor__Teleport_"] = false
    getgenv()["Toggle_Auto_win_survivor__fly_"] = false
    getgenv()["Toggle_Auto_Win_Beast"] = false
    getgenv()["Toggle_Auto_Save__Silent_"] = false
    getgenv()["Toggle_Auto_Save__Teleport_"] = false
    getgenv()["Toggle_Anti_AFK"] = false
    getgenv()["Toggle_Beast_Protection__Safe_Platform_"] = false
    getgenv()["Toggle_Auto_Hide_Hack"] = false
    getgenv()["Toggle_Wait_For_Exit_Beast_Farm"] = false
    getgenv()["Toggle_Auto_Rejoin__Disconnection_"] = false
    getgenv()["Toggle_Moderator_Alert_Kick"] = false

    local scroll = Instance.new("ScrollingFrame")
    scroll.Name = "FarmScroll"
    scroll.Size = UDim2.new(1, 0, 1, 0)
    scroll.BackgroundTransparency = 1
    scroll.BorderSizePixel = 0
    scroll.ScrollBarThickness = 4
    scroll.CanvasSize = UDim2.new(0, 0, 0, 1200)
    scroll.Parent = settingsPageH

    local columnsH = Instance.new("Frame", scroll)
    columnsH.Size = UDim2.new(1, 0, 0, 1000)
    columnsH.BackgroundTransparency = 1
    local pad = Instance.new("UIPadding", columnsH)
    pad.PaddingTop = UDim.new(0, 10)
    pad.PaddingLeft = UDim.new(0, 10)
    pad.PaddingRight = UDim.new(0, 10)

    local leftCol = Instance.new("Frame", columnsH)
    leftCol.Size = UDim2.new(0.5, -10, 0, 0)
    leftCol.AutomaticSize = Enum.AutomaticSize.Y
    leftCol.BackgroundTransparency = 1
    local ll = Instance.new("UIListLayout", leftCol)
    ll.Padding = UDim.new(0, 10)

    local rightCol = Instance.new("Frame", columnsH)
    rightCol.Size = UDim2.new(0.5, -10, 0, 0)
    rightCol.AutomaticSize = Enum.AutomaticSize.Y
    rightCol.Position = UDim2.new(0.5, 10, 0, 0)
    rightCol.BackgroundTransparency = 1
    local rl = Instance.new("UIListLayout", rightCol)
    rl.Padding = UDim.new(0, 10)

    local function CreateGroupbox(parent, title)
        local g = Instance.new("Frame")
        g.Size = UDim2.new(1, 0, 0, 0)
        g.AutomaticSize = Enum.AutomaticSize.Y
        g.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
        g.BackgroundTransparency = 0.7
        g.Parent = parent
        Instance.new("UICorner", g).CornerRadius = UDim.new(0, 8)
        local t = Instance.new("TextLabel", g)
        t.Size = UDim2.new(1, -20, 0, 35)
        t.Position = UDim2.new(0, 10, 0, 0)
        t.BackgroundTransparency = 1
        t.Text = title
        t.Font = Enum.Font.GothamBold
        t.TextSize = 13
        t.TextColor3 = Color3.fromRGB(255, 255, 255)
        t.TextXAlignment = Enum.TextXAlignment.Left
        local content = Instance.new("Frame", g)
        content.Size = UDim2.new(1, 0, 0, 0)
        content.Position = UDim2.new(0, 0, 0, 35)
        content.AutomaticSize = Enum.AutomaticSize.Y
        content.BackgroundTransparency = 1
        local cl = Instance.new("UIListLayout", content)
        cl.Padding = UDim.new(0, 5)
        local cp = Instance.new("UIPadding", content)
        cp.PaddingBottom = UDim.new(0, 8)
        cp.PaddingLeft = UDim.new(0, 10)
        cp.PaddingRight = UDim.new(0, 10)
        return g, content
    end

    local function CreateToggle(parent, text, default, callback)
        local key = "Toggle_" .. text:gsub("[^%w_]", "_")
        if getgenv().Eclipse_ToggleRegistry == nil then getgenv().Eclipse_ToggleRegistry = {} end
        local initial = default
        if getgenv()[key] ~= nil then
            initial = getgenv()[key]
        else
            getgenv()[key] = default
        end
        local toggleFrame = Instance.new("Frame", parent)
        toggleFrame.Size = UDim2.new(1, 0, 0, 22)
        toggleFrame.BackgroundTransparency = 1
        local label = Instance.new("TextLabel", toggleFrame)
        label.Size = UDim2.new(1, -50, 1, 0)
        label.BackgroundTransparency = 1
        label.Text = text
        label.Font = Enum.Font.GothamBold
        label.TextSize = 13
        label.TextColor3 = Color3.fromRGB(180, 180, 180)
        label.TextXAlignment = Enum.TextXAlignment.Left
        local toggle = Instance.new("TextButton", toggleFrame)
        toggle.Size = UDim2.new(0, 38, 0, 17)
        toggle.Position = UDim2.new(1, -40, 0.5, -9)
        toggle.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        toggle.BackgroundTransparency = initial and 0 or 1
        toggle.Text = ""
        toggle.AutoButtonColor = false
        Instance.new("UICorner", toggle).CornerRadius = UDim.new(1, 0)
        local stroke = Instance.new("UIStroke", toggle)
        stroke.Color = initial and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(100, 100, 100)
        stroke.Thickness = 1.5
        local circle = Instance.new("Frame", toggle)
        circle.Size = UDim2.new(0, 14, 0, 14)
        circle.Position = initial and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7)
        circle.BackgroundColor3 = initial and Color3.fromRGB(30, 30, 30) or Color3.fromRGB(220, 220, 220)
        circle.BorderSizePixel = 0
        Instance.new("UICorner", circle).CornerRadius = UDim.new(1, 0)
        local enabled = initial
        local function SetState(state, callCallback)
            enabled = state
            getgenv()[key] = state
            TweenService:Create(circle, TweenInfo.new(0.15, Enum.EasingStyle.Quad), {
                Position = enabled and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7),
                BackgroundColor3 = enabled and Color3.fromRGB(30, 30, 30) or Color3.fromRGB(220, 220, 220)
            }):Play()
            TweenService:Create(toggle, TweenInfo.new(0.15, Enum.EasingStyle.Quad), {
                BackgroundTransparency = enabled and 0 or 1,
                BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            }):Play()
            TweenService:Create(stroke, TweenInfo.new(0.15), {
                Color = enabled and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(100, 100, 100)
            }):Play()
            if callCallback and callback then
                pcall(callback, enabled)
            end
        end
        getgenv().Eclipse_ToggleRegistry[key] = SetState
        getgenv()["Eclipse_Apply_" .. key] = function()
            SetState(getgenv()[key], true)
        end
        toggle.MouseButton1Click:Connect(function()
            SetState(not enabled, true)
            if DoSave then pcall(DoSave) end
        end)
        if initial == true then
            task.spawn(function()
                task.wait(0.5)
                pcall(callback, true)
            end)
        end
        return toggleFrame
    end

    local function CreateSlider(parent, text, min, max, default, callback)
        local frame = Instance.new("Frame", parent)
        frame.Size = UDim2.new(1, 0, 0, 32)
        frame.BackgroundTransparency = 1
        local label = Instance.new("TextLabel", frame)
        label.Size = UDim2.new(1, 0, 0, 14)
        label.BackgroundTransparency = 1
        label.Text = text .. ": " .. tostring(default)
        label.Font = Enum.Font.Gotham
        label.TextSize = 11
        label.TextColor3 = Color3.fromRGB(255, 255, 255)
        label.TextXAlignment = Enum.TextXAlignment.Left
        local barBg = Instance.new("Frame", frame)
        barBg.Size = UDim2.new(1, 0, 0, 6)
        barBg.Position = UDim2.new(0, 0, 0, 20)
        barBg.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
        Instance.new("UICorner", barBg).CornerRadius = UDim.new(1, 0)
        local fill = Instance.new("Frame", barBg)
        fill.Size = UDim2.new((default - min) / (max - min), 0, 1, 0)
        fill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
        local dragging = false
        local function Update(input)
            local pos = math.clamp((input.Position.X - barBg.AbsolutePosition.X) / barBg.AbsoluteSize.X, 0, 1)
            local v = math.floor(min + (max - min) * pos)
            fill.Size = UDim2.new(pos, 0, 1, 0)
            label.Text = text .. ": " .. tostring(v)
            if callback then callback(v) end
        end
        barBg.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                Update(input)
            end
        end)
        UserInputService.InputChanged:Connect(function(input)
            if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then Update(input) end
        end)
        UserInputService.InputEnded:Connect(function() dragging = false end)
        return frame
    end

    local function Notify2(title, text)
        task.spawn(function()
            pcall(function()
                StarterGui:SetCore("SendNotification", {Title = title, Text = text, Duration = 3})
            end)
        end)
    end

    local function InGame()
        return LocalPlayer:FindFirstChild("TempPlayerStatsModule") ~= nil
    end
    local function IsBeast()
        local s = LocalPlayer:FindFirstChild("TempPlayerStatsModule")
        local b = s and s:FindFirstChild("IsBeast")
        return b and b.Value
    end
    local function IsCaptured()
        local s = LocalPlayer:FindFirstChild("TempPlayerStatsModule")
        local c = s and s:FindFirstChild("Captured")
        return c and c.Value
    end
    local function IsDead()
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        return hum and hum.Health <= 0
    end
    local function HasAnyOption()
        return Farm.AutoWinSurvivorTP or Farm.AutoWinSurvivorFly or Farm.AutoWinBeast or Farm.AutoSaveSilent or Farm.AutoSaveTP
    end
    local function GetHRP()
        local c = LocalPlayer.Character
        return c and c:FindFirstChild("HumanoidRootPart")
    end

    local function Cleanup(full)
        if Farm.FlyBV then pcall(function() Farm.FlyBV:Destroy() end) Farm.FlyBV = nil end
        if Farm.FlyBG then pcall(function() Farm.FlyBG:Destroy() end) Farm.FlyBG = nil end
        local hrp = GetHRP()
        if hrp then
            pcall(function() hrp.Anchored = false end)
            local ks = hrp:FindFirstChild("KSAttachmentZVel")
            if ks and ks:FindFirstChild("LinearVelocity") then
                pcall(function() ks.LinearVelocity.Enabled = true end)
            end
            pcall(function() hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0) end)
            pcall(function() hrp.AssemblyAngularVelocity = Vector3.new(0, 0, 0) end)
        end
        if Farm.SafePlatform then pcall(function() Farm.SafePlatform:Destroy() end) Farm.SafePlatform = nil end
        getgenv().AutoHelpSilent = false
        if full then
            Farm.AutoSaveSilent = false
            getgenv()["Toggle_Auto_Save__Silent_"] = false
        end
    end

    local function Stop(name)
        if Farm.Threads[name] then
            pcall(function()
                if typeof(Farm.Threads[name]) == "RBXScriptConnection" then Farm.Threads[name]:Disconnect() else task.cancel(Farm.Threads[name]) end
            end)
            Farm.Threads[name] = nil
        end
    end
    local function StopAll()
        for k,_ in pairs(Farm.Threads) do Stop(k) end
        Cleanup(true)
    end

    local function RevertToggle(text)
        local key = "Toggle_" .. text:gsub("[^%w_]", "_")
        task.spawn(function()
            task.wait(0.1)
            local fn = getgenv().Eclipse_ToggleRegistry and getgenv().Eclipse_ToggleRegistry[key]
            if fn then pcall(fn, false, false) end
        end)
    end
    local function CheckPerm(text, mode)
        if not InGame() then return true end
        if mode == "Beast" then
            if not IsBeast() then
                Notify2("Eclipse", "Você precisa ser Fera para usar " .. text)
                RevertToggle(text)
                return false
            end
        else
            if IsBeast() then
                Notify2("Eclipse", "Você precisa ser Survivor para usar " .. text)
                RevertToggle(text)
                return false
            end
            if IsDead() then
                Notify2("Eclipse", "Você precisa estar vivo")
                RevertToggle(text)
                return false
            end
            if IsCaptured() then
                Notify2("Eclipse", "Você foi capturado")
                RevertToggle(text)
                return false
            end
        end
        return true
    end

    local function GetBeastHRP()
        for _,plr in pairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer then
                local s = plr:FindFirstChild("TempPlayerStatsModule")
                local b = s and s:FindFirstChild("IsBeast")
                if b and b.Value and plr.Character then
                    return plr.Character:FindFirstChild("HumanoidRootPart")
                end
            end
        end
        return nil
    end
    local function GetComputers()
        local list = {}
        for _,v in pairs(workspace:GetDescendants()) do
            if v:IsA("Model") and v:FindFirstChild("Screen") then
                local seat = nil
                for _,d in pairs(v:GetDescendants()) do
                    if d:FindFirstChild("Event") then seat = d break end
                end
                if seat then table.insert(list, {Screen = v.Screen, Seat = seat}) end
            end
        end
        return list
    end
    local function IsPCDone(pc)
        return pc.Screen.BrickColor == BrickColor.new("Dark green")
    end
    local function GetExit()
        for _,v in pairs(workspace:GetDescendants()) do
            if v.Name == "ExitDoor" or v.Name == "Exit" then
                return v:IsA("BasePart") and v or v:FindFirstChildWhichIsA("BasePart")
            end
        end
        return nil
    end

    local function SetEnableAutoFarm(state)
        Farm.EnableAutoFarm = state
        if not state then
            local subs = {"Auto Win Survivor (Teleport)", "Auto win survivor (fly)", "Auto Win Beast", "Auto Save (Silent)", "Auto Save (Teleport)"}
            for _,name in pairs(subs) do
                RevertToggle(name)
            end
            Farm.AutoWinSurvivorTP = false
            Farm.AutoWinSurvivorFly = false
            Farm.AutoWinBeast = false
            Farm.AutoSaveSilent = false
            Farm.AutoSaveTP = false
            StopAll()
            Notify2("Auto Farm", "Auto Farm desligado - voltando ao normal")
            return
        end
        if not HasAnyOption() then
            Notify2("Auto Farm", "Ative uma opção primeiro! Ex: Auto Win Survivor")
            return
        end
        Notify2("Auto Farm", "Auto Farm ligado - executando opções escolhidas")
        Stop("AutoFarm")
        Farm.Threads.AutoFarm = task.spawn(function()
            while Farm.EnableAutoFarm do
                task.wait(0.3)
                if not HasAnyOption() then task.wait(0.5) continue end
                if InGame() and (IsBeast() or IsDead() or IsCaptured()) then task.wait(0.5) continue end
                local hrp = GetHRP()
                if not hrp then continue end
                if Farm.BeastProtection then
                    local beast = GetBeastHRP()
                    if beast and (beast.Position - hrp.Position).Magnitude < 30 then task.wait(1) continue end
                end
                local best, bestDist = nil, math.huge
                for _,pc in pairs(GetComputers()) do
                    if not IsPCDone(pc) then
                        local d = (pc.Seat.Position - hrp.Position).Magnitude
                        if d < bestDist then bestDist = d best = pc end
                    end
                end
                if best then
                    local beast = GetBeastHRP()
                    if beast and (beast.Position - best.Seat.Position).Magnitude < 20 then task.wait(0.5) continue end
                    if Farm.AutoHideHack and beast and (beast.Position - best.Seat.Position).Magnitude < 25 then task.wait(0.5) continue end
                    if hrp:FindFirstChild("KSAttachmentZVel") then
                        pcall(function() hrp.KSAttachmentZVel.LinearVelocity.Enabled = false end)
                    end
                    pcall(function() LocalPlayer.Character:PivotTo(best.Seat.CFrame) end)
                    task.wait(0.2)
                    pcall(function() Remote:FireServer("Input", "Trigger", true, best.Seat.Event) end)
                    task.wait(0.1)
                    pcall(function() Remote:FireServer("Input", "Action", true) end)
                    task.wait(0.4)
                    pcall(function() Remote:FireServer("SetPlayerMinigameResult", true) end)
                    if hrp:FindFirstChild("KSAttachmentZVel") then
                        pcall(function() hrp.KSAttachmentZVel.LinearVelocity.Enabled = true end)
                    end
                    local waited = 0
                    while Farm.EnableAutoFarm and HasAnyOption() and not IsPCDone(best) and waited < 30 do
                        task.wait(0.5)
                        waited = waited + 0.5
                        pcall(function() Remote:FireServer("Input", "Trigger", true, best.Seat.Event) end)
                        pcall(function() Remote:FireServer("Input", "Action", true) end)
                    end
                else
                    task.wait(1)
                end
            end
            Cleanup(false)
        end)
    end

    local function SetWinSurvivorTP(state)
        if state and not Farm.EnableAutoFarm then
            Notify2("Auto Farm", "Liga o Enable Auto Farm primeiro!")
            RevertToggle("Auto Win Survivor (Teleport)")
            Farm.AutoWinSurvivorTP = false
            return
        end
        if state and not CheckPerm("Auto Win Survivor (Teleport)", "Survivor") then Farm.AutoWinSurvivorTP = false return end
        Farm.AutoWinSurvivorTP = state
        Stop("WinTP")
        if not state then return end
        if Farm.EnableAutoFarm and HasAnyOption() and not Farm.Threads.AutoFarm then SetEnableAutoFarm(true) end
        Farm.Threads.WinTP = RunService.Heartbeat:Connect(function()
            if not Farm.EnableAutoFarm or not Farm.AutoWinSurvivorTP then return end
            local hrp = GetHRP()
            if not hrp then return end
            local allDone = true
            for _,pc in pairs(GetComputers()) do
                if not IsPCDone(pc) then allDone = false break end
            end
            if allDone then
                local exit = GetExit()
                if exit then hrp.CFrame = CFrame.new(exit.Position + Vector3.new(0, 3, 0)) end
            end
        end)
    end

    local function SetWinSurvivorFly(state)
        if state and not Farm.EnableAutoFarm then
            Notify2("Auto Farm", "Liga o Enable Auto Farm primeiro!")
            RevertToggle("Auto win survivor (fly)")
            Farm.AutoWinSurvivorFly = false
            return
        end
        if state and not CheckPerm("Auto win survivor (fly)", "Survivor") then Farm.AutoWinSurvivorFly = false return end
        Farm.AutoWinSurvivorFly = state
        Stop("WinFly")
        Cleanup(false)
        if not state then return end
        if Farm.EnableAutoFarm and HasAnyOption() and not Farm.Threads.AutoFarm then SetEnableAutoFarm(true) end
        Farm.Threads.WinFly = task.spawn(function()
            while Farm.AutoWinSurvivorFly do
                task.wait(0.05)
                if not Farm.EnableAutoFarm then task.wait(0.2) continue end
                local hrp = GetHRP()
                local exit = GetExit()
                if hrp and exit then
                    if not Farm.FlyBV then
                        Farm.FlyBV = Instance.new("BodyVelocity", hrp)
                        Farm.FlyBV.MaxForce = Vector3.new(1e9, 1e9, 1e9)
                        Farm.FlyBG = Instance.new("BodyGyro", hrp)
                        Farm.FlyBG.MaxTorque = Vector3.new(1e9, 1e9, 1e9)
                    end
                    local target = exit.Position + Vector3.new(0, 3, 0)
                    local dir = target - hrp.Position
                    Farm.FlyBV.Velocity = dir.Magnitude < 5 and Vector3.new(0,0,0) or dir.Unit * Farm.FlySpeed
                    Farm.FlyBG.CFrame = CFrame.new(hrp.Position, target)
                end
            end
            Cleanup(false)
        end)
    end

    local function SetWinBeast(state)
        if state and not Farm.EnableAutoFarm then
            Notify2("Auto Farm", "Liga o Enable Auto Farm primeiro!")
            RevertToggle("Auto Win Beast")
            Farm.AutoWinBeast = false
            return
        end
        if state and not CheckPerm("Auto Win Beast", "Beast") then Farm.AutoWinBeast = false return end
        Farm.AutoWinBeast = state
        Stop("WinBeast")
        Cleanup(false)
        if not state then return end
        if Farm.EnableAutoFarm and HasAnyOption() and not Farm.Threads.AutoFarm then SetEnableAutoFarm(true) end
        Farm.Threads.WinBeast = task.spawn(function()
            while Farm.AutoWinBeast do
                task.wait(0.05)
                if not Farm.EnableAutoFarm then task.wait(0.2) continue end
                if InGame() and not IsBeast() then task.wait(0.2) continue end
                local hrp = GetHRP()
                if hrp then
                    if Farm.WaitForExitBeast then
                        local exit = GetExit()
                        if exit then hrp.CFrame = CFrame.new(exit.Position + Vector3.new(0, 3, 0)) end
                    else
                        local best, bestDist = nil, math.huge
                        for _,plr in pairs(Players:GetPlayers()) do
                            if plr ~= LocalPlayer and plr.Character then
                                local o = plr.Character:FindFirstChild("HumanoidRootPart")
                                if o then
                                    local d = (o.Position - hrp.Position).Magnitude
                                    if d < bestDist then bestDist = d best = o end
                                end
                            end
                        end
                        if best then
                            local dir = (best.Position - hrp.Position)
                            if dir.Magnitude > 3 then
                                hrp.CFrame = CFrame.new(hrp.Position + dir.Unit * (Farm.FlySpeed * 0.05), best.Position)
                            else
                                hrp.CFrame = CFrame.new(best.Position + Vector3.new(0, 0, 3), best.Position)
                            end
                        end
                    end
                end
            end
            Cleanup(false)
        end)
    end

    local function SetSaveSilent(state)
        if state and not Farm.EnableAutoFarm then
            Notify2("Auto Farm", "Liga o Enable Auto Farm primeiro!")
            RevertToggle("Auto Save (Silent)")
            Farm.AutoSaveSilent = false
            return
        end
        if state and not CheckPerm("Auto Save (Silent)", "Survivor") then Farm.AutoSaveSilent = false return end
        Farm.AutoSaveSilent = state
        getgenv().AutoHelpSilent = state
        Stop("SaveSilent")
        if not state then
            Cleanup(false)
            return
        end
        if Farm.EnableAutoFarm and HasAnyOption() and not Farm.Threads.AutoFarm then SetEnableAutoFarm(true) end
        Farm.Threads.SaveSilent = task.spawn(function()
            while Farm.AutoSaveSilent do
                task.wait(0.5)
                if not Farm.EnableAutoFarm then continue end
                for _,plr in pairs(Players:GetPlayers()) do
                    if plr ~= LocalPlayer then
                        local stats = plr:FindFirstChild("TempPlayerStatsModule")
                        local captured = stats and stats:FindFirstChild("Captured")
                        if captured and captured.Value then
                            for _,v in pairs(workspace:GetDescendants()) do
                                if v.Name == "Capsule" or v.Name == "FreezePod" then
                                    for _,d in pairs(v:GetDescendants()) do
                                        if d:FindFirstChild("Event") then
                                            while captured.Value and Farm.AutoSaveSilent and Farm.EnableAutoFarm do
                                                task.wait(0.05)
                                                pcall(function() Remote:FireServer("Input", "Trigger", true, d.Event) end)
                                                pcall(function() Remote:FireServer("Input", "Action", true) end)
                                                if not captured.Value then break end
                                            end
                                            break
                                        end
                                    end
                                    break
                                end
                            end
                        end
                    end
                end
            end
            Cleanup(false)
        end)
    end

    local function SetSaveTP(state)
        if state and not Farm.EnableAutoFarm then
            Notify2("Auto Farm", "Liga o Enable Auto Farm primeiro!")
            RevertToggle("Auto Save (Teleport)")
            Farm.AutoSaveTP = false
            return
        end
        if state and not CheckPerm("Auto Save (Teleport)", "Survivor") then Farm.AutoSaveTP = false return end
        Farm.AutoSaveTP = state
        Stop("SaveTP")
        if not state then
            Cleanup(false)
            return
        end
        if Farm.EnableAutoFarm and HasAnyOption() and not Farm.Threads.AutoFarm then SetEnableAutoFarm(true) end
        Farm.Threads.SaveTP = task.spawn(function()
            while Farm.AutoSaveTP do
                task.wait(0.5)
                if not Farm.EnableAutoFarm then continue end
                local hrp = GetHRP()
                if hrp then
                    local myPos = hrp.Position
                    for _,plr in pairs(Players:GetPlayers()) do
                        if plr ~= LocalPlayer then
                            local stats = plr:FindFirstChild("TempPlayerStatsModule")
                            local captured = stats and stats:FindFirstChild("Captured")
                            if captured and captured.Value then
                                for _,v in pairs(workspace:GetDescendants()) do
                                    if v.Name == "Capsule" or v.Name == "FreezePod" then
                                        local part = v:IsA("BasePart") and v or v:FindFirstChildWhichIsA("BasePart")
                                        if part then
                                            hrp.CFrame = CFrame.new(part.Position + Vector3.new(0, 0, 3))
                                            task.wait(0.3)
                                            for _,d in pairs(v:GetDescendants()) do
                                                if d:FindFirstChild("Event") then
                                                    pcall(function() Remote:FireServer("Input", "Trigger", true, d.Event) end)
                                                    pcall(function() Remote:FireServer("Input", "Action", true) end)
                                                    break
                                                end
                                            end
                                            task.wait(0.5)
                                            hrp.CFrame = CFrame.new(myPos)
                                        end
                                        break
                                    end
                                end
                            end
                        end
                    end
                end
            end
            Cleanup(false)
        end)
    end

    local function SetAntiAFK(state)
        Farm.AntiAFK = state
        Stop("AFK")
        if not state then return end
        Farm.Threads.AFK = LocalPlayer.Idled:Connect(function()
            if Farm.AntiAFK then VirtualUser:CaptureController() VirtualUser:ClickButton2(Vector2.new(0,0)) end
        end)
    end
    local function SetBeastProtection(state)
        Farm.BeastProtection = state
        if not state then Cleanup(false) end
    end
    local function SetAutoHideHack(state) Farm.AutoHideHack = state end
    local function SetWaitForExit(state) Farm.WaitForExitBeast = state end
    local function SetAutoRejoin(state)
        Farm.AutoRejoin = state
        Stop("Rejoin")
        if not state then return end
        getgenv().Eclipse_AutoRejoin = true
    end
    local function SetModeratorAlert(state)
        Farm.ModeratorAlert = state
        Stop("Mod")
        if not state then return end
        Farm.Threads.Mod = Players.PlayerAdded:Connect(function(plr)
            if not Farm.ModeratorAlert then return end
            local name = string.lower(plr.Name)
            if string.find(name, "mod") or string.find(name, "admin") then
                Notify2("ALERTA", "Moderador entrou: " .. plr.Name)
                task.wait(1)
                pcall(function() TeleportService:Teleport(game.PlaceId) end)
            end
        end)
    end

    local boxMain, contentMain = CreateGroupbox(leftCol, "Main Farming (BETA)")
    boxMain.LayoutOrder = 1
    CreateToggle(contentMain, "Enable Auto Farm", false, function(s) SetEnableAutoFarm(s) end)
    CreateToggle(contentMain, "Auto Win Survivor (TP)", false, function(s) SetWinSurvivorTP(s) end)
    CreateToggle(contentMain, "Auto win survivor (fly)", false, function(s) SetWinSurvivorFly(s) end)
    CreateToggle(contentMain, "Auto Win Beast", false, function(s) SetWinBeast(s) end)
    CreateToggle(contentMain, "Auto Save (Silent)", false, function(s) SetSaveSilent(s) end)
    CreateToggle(contentMain, "Auto Save (TP)", false, function(s) SetSaveTP(s) end)

    local boxSettings, contentSettings = CreateGroupbox(rightCol, "Farm Settings")
    boxSettings.LayoutOrder = 1
    CreateToggle(contentSettings, "Anti AFK", false, function(s) SetAntiAFK(s) end)
    CreateToggle(contentSettings, "Beast Protection (Safe Platform)", false, function(s) SetBeastProtection(s) end)
    CreateToggle(contentSettings, "Auto-Hide Hack", false, function(s) SetAutoHideHack(s) end)
    CreateToggle(contentSettings, "Wait For Exit Beast Farm", false, function(s) SetWaitForExit(s) end)
    CreateToggle(contentSettings, "Auto Rejoin (Disconnection)", false, function(s) SetAutoRejoin(s) end)
    CreateToggle(contentSettings, "Moderator Alert/Kick", false, function(s) SetModeratorAlert(s) end)
    CreateSlider(contentSettings, "Fly Farm Speed", 5, 100, 22, function(v) Farm.FlySpeed = v end)
end

do
    local settingsPageH = pages["HUD"]
    local TweenService = game:GetService("TweenService")
    local Players = game:GetService("Players")
    local LocalPlayer = Players.LocalPlayer
    local player = LocalPlayer
    local UserInputService = game:GetService("UserInputService")
    local RunService = game:GetService("RunService")
    local HttpService = game:GetService("HttpService")

    if getgenv().Eclipse_AnalogLoop then pcall(function() getgenv().Eclipse_AnalogLoop:Disconnect() end) getgenv().Eclipse_AnalogLoop = nil end
    if getgenv().Eclipse_JumpLoop then pcall(function() task.cancel(getgenv().Eclipse_JumpLoop) end) getgenv().Eclipse_JumpLoop = nil end
    if getgenv().Eclipse_JumpConn then pcall(function() getgenv().Eclipse_JumpConn:Disconnect() end) getgenv().Eclipse_JumpConn = nil end
    if getgenv().Eclipse_JumpConn2 then pcall(function() getgenv().Eclipse_JumpConn2:Disconnect() end) getgenv().Eclipse_JumpConn2 = nil end
    if getgenv().Eclipse_HookLoop then pcall(function() task.cancel(getgenv().Eclipse_HookLoop) end) getgenv().Eclipse_HookLoop = nil end
    if getgenv().Eclipse_ECHook then pcall(function() getgenv().Eclipse_ECHook:Disconnect() end) getgenv().Eclipse_ECHook = nil end

    for _,v in pairs(settingsPageH:GetChildren()) do
        if v:IsA("Frame") or v:IsA("UIListLayout") or v:IsA("UIPadding") then
            v:Destroy()
        end
    end

    local columnsH = Instance.new("Frame", settingsPageH)
    columnsH.Name = "ColumnsContainer"
    columnsH.Size = UDim2.new(1, 0, 0, 0)
    columnsH.AutomaticSize = Enum.AutomaticSize.Y
    columnsH.BackgroundTransparency = 1

    local padding = Instance.new("UIPadding", columnsH)
    padding.PaddingTop = UDim.new(0, 10)
    padding.PaddingBottom = UDim.new(0, 10)
    padding.PaddingLeft = UDim.new(0, 10)
    padding.PaddingRight = UDim.new(0, 10)

    local leftColH = Instance.new("Frame", columnsH)
    leftColH.Name = "LeftColumn"
    leftColH.Size = UDim2.new(0.5, -10, 0, 0)
    leftColH.AutomaticSize = Enum.AutomaticSize.Y
    leftColH.BackgroundTransparency = 1
    local leftList = Instance.new("UIListLayout", leftColH)
    leftList.Padding = UDim.new(0, 10)
    leftList.SortOrder = Enum.SortOrder.LayoutOrder

    local rightColH = Instance.new("Frame", columnsH)
    rightColH.Name = "RightColumn"
    rightColH.Size = UDim2.new(0.5, -10, 0, 0)
    rightColH.AutomaticSize = Enum.AutomaticSize.Y
    rightColH.Position = UDim2.new(0.5, 10, 0, 0)
    rightColH.BackgroundTransparency = 1
    local rightList = Instance.new("UIListLayout", rightColH)
    rightList.Padding = UDim.new(0, 10)
    rightList.SortOrder = Enum.SortOrder.LayoutOrder

    local SAVE_FILE = "Eclipse_JumpButtons_Save.json"
    local SaveData = {
        JumpEnabled = false, JumpX = 0, JumpY = 0, JumpScale = 1,
        ThumbstickEnabled = false, ThumbstickX = 0, ThumbstickY = 0,
        EEnabled = false, EX = 0, EY = 0, ESize = 30,
        CEnabled = false, CX = 0, CY = 0, CSize = 30,
    }
    local function LoadSave()
        local ok, data = pcall(function()
            if isfile and isfile(SAVE_FILE) then return HttpService:JSONDecode(readfile(SAVE_FILE)) end
            return nil
        end)
        if ok and data and typeof(data) == "table" then for k, v in pairs(data) do SaveData[k] = v end end
        if getgenv and getgenv().Eclipse_JumpSave then for k, v in pairs(getgenv().Eclipse_JumpSave) do SaveData[k] = v end end
    end
    local function DoSave()
        if getgenv then getgenv().Eclipse_JumpSave = SaveData end
        pcall(function() if writefile then writefile(SAVE_FILE, HttpService:JSONEncode(SaveData)) end end)
    end
    LoadSave()

    local SLIDER_H = 32
    local function AnimateSliders(sliders, show)
        for _, frame in pairs(sliders) do
            if not frame then continue end
            if show then
                frame.Visible = true
                frame.Size = UDim2.new(1, 0, 0, 0)
                frame.ClipsDescendants = true
                TweenService:Create(frame, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                    Size = UDim2.new(1, 0, 0, SLIDER_H)
                }):Play()
            else
                TweenService:Create(frame, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
                    Size = UDim2.new(1, 0, 0, 0)
                }):Play()
                task.delay(0.2, function()
                    if frame then frame.Visible = false end
                end)
            end
        end
    end

    local function CreateGroupbox(parent, title)
        local groupbox = Instance.new("Frame")
        groupbox.Size = UDim2.new(1, 0, 0, 0)
        groupbox.AutomaticSize = Enum.AutomaticSize.Y
        groupbox.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
        groupbox.BackgroundTransparency = 0.7
        groupbox.Parent = parent
        Instance.new("UICorner", groupbox).CornerRadius = UDim.new(0, 8)
        local st = Instance.new("UIStroke", groupbox)
        st.Color = Color3.fromRGB(0, 0, 0)
        st.Thickness = 1
        st.Transparency = 0.2

        local titleLabel = Instance.new("TextLabel", groupbox)
        titleLabel.Name = "Title"
        titleLabel.Size = UDim2.new(1, -20, 0, 35)
        titleLabel.Position = UDim2.new(0, 10, 0, 0)
        titleLabel.BackgroundTransparency = 1
        titleLabel.Text = title
        titleLabel.Font = Enum.Font.GothamBold
        titleLabel.TextSize = 13
        titleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
        titleLabel.TextXAlignment = Enum.TextXAlignment.Left

        local content = Instance.new("Frame", groupbox)
        content.Name = "Content"
        content.Size = UDim2.new(1, 0, 0, 0)
        content.Position = UDim2.new(0, 0, 0, 35)
        content.AutomaticSize = Enum.AutomaticSize.Y
        content.BackgroundTransparency = 1
        local cl = Instance.new("UIListLayout", content)
        cl.SortOrder = Enum.SortOrder.LayoutOrder
        cl.Padding = UDim.new(0, 5)
        local cp = Instance.new("UIPadding", content)
        cp.PaddingTop = UDim.new(0, 2)
        cp.PaddingBottom = UDim.new(0, 8)
        cp.PaddingLeft = UDim.new(0, 10)
        cp.PaddingRight = UDim.new(0, 10)

        return groupbox, content
    end

    local function CreateToggle(parent, text, default, callback)
        local key = "Toggle_" .. text:gsub("[^%w_]", "_")
        if getgenv().Eclipse_ToggleRegistry == nil then getgenv().Eclipse_ToggleRegistry = {} end

        local initial = default
        if getgenv()[key] ~= nil then
            initial = getgenv()[key]
        else
            getgenv()[key] = default
        end

        local toggleFrame = Instance.new("Frame", parent)
        toggleFrame.Size = UDim2.new(1, 0, 0, 22)
        toggleFrame.BackgroundTransparency = 1

        local label = Instance.new("TextLabel", toggleFrame)
        label.Size = UDim2.new(1, -50, 1, 0)
        label.BackgroundTransparency = 1
        label.Text = text
        label.Font = Enum.Font.GothamBold
        label.TextSize = 13
        label.TextColor3 = Color3.fromRGB(180, 180, 180)
        label.TextXAlignment = Enum.TextXAlignment.Left

        local toggle = Instance.new("TextButton", toggleFrame)
        toggle.Size = UDim2.new(0, 38, 0, 17)
        toggle.Position = UDim2.new(1, -40, 0.5, -9)
        toggle.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        toggle.BackgroundTransparency = initial and 0 or 1
        toggle.Text = ""
        toggle.AutoButtonColor = false
        Instance.new("UICorner", toggle).CornerRadius = UDim.new(1, 0)

        local stroke = Instance.new("UIStroke", toggle)
        stroke.Color = initial and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(100, 100, 100)
        stroke.Thickness = 1.5

        local circle = Instance.new("Frame", toggle)
        circle.Size = UDim2.new(0, 14, 0, 14)
        circle.Position = initial and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7)
        circle.BackgroundColor3 = initial and Color3.fromRGB(30, 30, 30) or Color3.fromRGB(220, 220, 220)
        circle.BorderSizePixel = 0
        Instance.new("UICorner", circle).CornerRadius = UDim.new(1, 0)

        local enabled = initial

        local function SetState(state, callCallback)
            enabled = state
            getgenv()[key] = state
            TweenService:Create(circle, TweenInfo.new(0.15, Enum.EasingStyle.Quad), {
                Position = enabled and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7),
                BackgroundColor3 = enabled and Color3.fromRGB(30, 30, 30) or Color3.fromRGB(220, 220, 220)
            }):Play()
            TweenService:Create(toggle, TweenInfo.new(0.15, Enum.EasingStyle.Quad), {
                BackgroundTransparency = enabled and 0 or 1,
                BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            }):Play()
            TweenService:Create(stroke, TweenInfo.new(0.15), {
                Color = enabled and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(100, 100, 100)
            }):Play()
            if callCallback and callback then pcall(callback, enabled) end
        end

        getgenv().Eclipse_ToggleRegistry[key] = SetState
        getgenv()["Eclipse_Apply_" .. key] = function() SetState(getgenv()[key], true) end

        toggle.MouseButton1Click:Connect(function()
            SetState(not enabled, true)
            pcall(DoSave)
        end)

        if initial == true then
            task.spawn(function()
                task.wait(0.5)
                pcall(callback, true)
            end)
        end

        return toggleFrame
    end

    local function CreateSlider(parent, text, min, max, default, callback)
        local frame = Instance.new("Frame", parent)
        frame.Size = UDim2.new(1, 0, 0, SLIDER_H)
        frame.BackgroundTransparency = 1
        frame.ClipsDescendants = true

        local label = Instance.new("TextLabel", frame)
        label.Size = UDim2.new(1, 0, 0, 14)
        label.BackgroundTransparency = 1
        label.Text = text .. ": " .. tostring(math.floor(default * 10) / 10)
        label.Font = Enum.Font.Gotham
        label.TextSize = 11
        label.TextColor3 = Color3.fromRGB(255, 255, 255)
        label.TextXAlignment = Enum.TextXAlignment.Left

        local barBg = Instance.new("Frame", frame)
        barBg.Size = UDim2.new(1, 0, 0, 6)
        barBg.Position = UDim2.new(0, 0, 0, 20)
        barBg.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
        Instance.new("UICorner", barBg).CornerRadius = UDim.new(1, 0)

        local fill = Instance.new("Frame", barBg)
        fill.Size = UDim2.new((default - min) / (max - min), 0, 1, 0)
        fill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

        local value = default
        local dragging = false
        local function Update(input)
            local pos = math.clamp((input.Position.X - barBg.AbsolutePosition.X) / barBg.AbsoluteSize.X, 0, 1)
            value = min + (max - min) * pos
            value = math.floor(value * 10) / 10
            fill.Size = UDim2.new(pos, 0, 1, 0)
            label.Text = text .. ": " .. tostring(value)
            if callback then callback(value) end
        end
        barBg.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                Update(input)
            end
        end)
        UserInputService.InputChanged:Connect(function(input)
            if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                Update(input)
            end
        end)
        UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = false
            end
        end)
        return frame
    end

    getgenv().Eclipse_OrigEC = getgenv().Eclipse_OrigEC or {}
    local applyingEC = false

    local function GetOriginal(btn, key)
        if not btn then return nil, nil end
        local saved = getgenv().Eclipse_OrigEC[key]
        if saved then return saved.pos, saved.size end
        local pos, size = btn.Position, btn.Size
        getgenv().Eclipse_OrigEC[key] = {pos = pos, size = size}
        return pos, size
    end

    local function GetTouchFrame()
        local pg = player:FindFirstChild("PlayerGui")
        local tg = pg and pg:FindFirstChild("TouchGui")
        return tg and tg:FindFirstChild("TouchControlFrame")
    end
    local function GetJumpButton() local tf = GetTouchFrame() return tf and tf:FindFirstChild("JumpButton") end
    local function GetThumbstick() local tf = GetTouchFrame() return tf and (tf:FindFirstChild("ThumbstickFrame") or tf:FindFirstChild("DynamicThumbstickFrame")) end

    local JumpEnabled = SaveData.JumpEnabled
    local JumpX = SaveData.JumpX
    local JumpY = SaveData.JumpY
    local JumpScale = SaveData.JumpScale
    local JumpSliders = {}
    local ThumbstickEnabled = SaveData.ThumbstickEnabled
    local ThumbstickX = SaveData.ThumbstickX
    local ThumbstickY = SaveData.ThumbstickY
    local ThumbstickSliders = {}
    local EEnabled = SaveData.EEnabled local EX = SaveData.EX local EY = SaveData.EY local ESize = SaveData.ESize local ESliders = {}
    local CEnabled = SaveData.CEnabled local CX = SaveData.CX local CY = SaveData.CY local CSize = SaveData.CSize local CSliders = {}

    local function ScaleSize(s, scale) return UDim2.new(s.X.Scale * scale, s.X.Offset * scale, s.Y.Scale * scale, s.Y.Offset * scale) end
    local analogDragging = false

    local function ApplyThumbstick()
        local t = GetThumbstick()
        if not t then return end
        local orig = GetOriginal(t, "Thumbstick")
        if not orig then return end
        pcall(function()
            if ThumbstickEnabled then
                t.Position = UDim2.new(orig.X.Scale, orig.X.Offset + (ThumbstickX * 5), orig.Y.Scale, orig.Y.Offset + (ThumbstickY * 5))
            else
                if t.Position ~= orig then t.Position = orig end
            end
        end)
    end

    local function ApplyJump()
        local b = GetJumpButton() if not b then return end
        local orig, osize = GetOriginal(b, "Jump") if not orig then return end
        pcall(function()
            if JumpEnabled then
                b.Position = UDim2.new(orig.X.Scale, orig.X.Offset + (JumpX * 5), orig.Y.Scale, orig.Y.Offset + (JumpY * 5))
                b.Size = ScaleSize(osize, JumpScale)
            else
                if b.Position ~= orig or b.Size ~= osize then b.Position = orig b.Size = osize end
            end
        end)
    end

    local function GetButtonByText(text)
        local pg = player:FindFirstChild("PlayerGui") if not pg then return nil end
        local cg = pg:FindFirstChild("ContextActionGui")
        if cg then
            for _, b in ipairs(cg:GetDescendants()) do
                if b.Name == "ContextActionButton" and (b:IsA("ImageButton") or b:IsA("TextButton")) then
                    local title = b:FindFirstChild("ActionTitle", true)
                    if title and title:IsA("TextLabel") then
                        local clean = title.Text:gsub("%s+", ""):upper()
                        if clean == text:upper() then return b end
                    end
                end
            end
        end
        for _, desc in ipairs(pg:GetDescendants()) do
            if (desc:IsA("ImageButton") or desc:IsA("TextButton")) and desc.Name:find("ContextAction") then
                local title = desc:FindFirstChild("ActionTitle", true)
                if title and title:IsA("TextLabel") and title.Text:gsub("%s+", ""):upper() == text:upper() then
                    return desc
                end
            end
        end
        return nil
    end

    local function ApplyEButton()
        local B = GetButtonByText("E") if not B then return end
        local orig, osize = GetOriginal(B, "E") if not orig then return end
        if applyingEC then return end
        applyingEC = true
        pcall(function()
            if EEnabled then
                local wantPos = UDim2.new(orig.X.Scale, orig.X.Offset + (EX * 5), orig.Y.Scale, orig.Y.Offset + (EY * 5))
                local wantSize = UDim2.fromOffset(ESize, ESize)
                if B.Position ~= wantPos then B.Position = wantPos end
                if B.Size ~= wantSize then B.Size = wantSize end
            else
                if B.Position ~= orig or B.Size ~= osize then B.Position = orig B.Size = osize end
            end
        end)
        applyingEC = false
    end

    local function ApplyCButton()
        local B = GetButtonByText("C") if not B then return end
        local orig, osize = GetOriginal(B, "C") if not orig then return end
        if applyingEC then return end
        applyingEC = true
        pcall(function()
            if CEnabled then
                local wantPos = UDim2.new(orig.X.Scale, orig.X.Offset + (CX * 5), orig.Y.Scale, orig.Y.Offset + (CY * 5))
                local wantSize = UDim2.fromOffset(CSize, CSize)
                if B.Position ~= wantPos then B.Position = wantPos end
                if B.Size ~= wantSize then B.Size = wantSize end
            else
                if B.Position ~= orig or B.Size ~= osize then B.Position = orig B.Size = osize end
            end
        end)
        applyingEC = false
    end

    local function ApplyAll()
        ApplyJump()
        ApplyEButton()
        ApplyCButton()
        ApplyThumbstick()
    end

    UserInputService.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch then analogDragging = true end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch then
            analogDragging = false
            if ThumbstickEnabled then ApplyThumbstick() end
        end
    end)

    local boxClassic, contentClassic = CreateGroupbox(leftColH, "Analog")
    boxClassic.LayoutOrder = 3
    CreateToggle(contentClassic, "Enable Analog", ThumbstickEnabled, function(state)
        ThumbstickEnabled = state SaveData.ThumbstickEnabled = state DoSave()
        ApplyThumbstick()
        AnimateSliders(ThumbstickSliders, state)
    end)
    ThumbstickSliders.X = CreateSlider(contentClassic, "Thumbstick X", -100, 100, ThumbstickX, function(v) ThumbstickX = v SaveData.ThumbstickX = v DoSave() if ThumbstickEnabled then ApplyThumbstick() end end)
    ThumbstickSliders.Y = CreateSlider(contentClassic, "Thumbstick Y", -100, 100, ThumbstickY, function(v) ThumbstickY = v SaveData.ThumbstickY = v DoSave() if ThumbstickEnabled then ApplyThumbstick() end end)
    for _, s in pairs(ThumbstickSliders) do if s then s.Visible = ThumbstickEnabled if not ThumbstickEnabled then s.Size = UDim2.new(1, 0, 0, 0) end end end

    local boxJump, contentJump = CreateGroupbox(leftColH, "Jump")
    boxJump.LayoutOrder = 4
    CreateToggle(contentJump, "Enable Jump", JumpEnabled, function(state)
        JumpEnabled = state SaveData.JumpEnabled = state DoSave() ApplyJump()
        AnimateSliders(JumpSliders, state)
    end)
    JumpSliders.X = CreateSlider(contentJump, "Jump X", -100, 100, JumpX, function(v) JumpX = v SaveData.JumpX = v DoSave() if JumpEnabled then ApplyJump() end end)
    JumpSliders.Y = CreateSlider(contentJump, "Jump Y", -100, 100, JumpY, function(v) JumpY = v SaveData.JumpY = v DoSave() if JumpEnabled then ApplyJump() end end)
    JumpSliders.Scale = CreateSlider(contentJump, "Jump Scale", 0.5, 2, JumpScale, function(v) JumpScale = v SaveData.JumpScale = v DoSave() if JumpEnabled then ApplyJump() end end)
    for _, s in pairs(JumpSliders) do if s then s.Visible = JumpEnabled if not JumpEnabled then s.Size = UDim2.new(1, 0, 0, 0) end end end

    local boxE, contentE = CreateGroupbox(rightColH, "Button E")
    boxE.LayoutOrder = 4
    CreateToggle(contentE, "Enable E", EEnabled, function(state) EEnabled = state SaveData.EEnabled = state DoSave() ApplyEButton() AnimateSliders(ESliders, state) end)
    ESliders.X = CreateSlider(contentE, "E X", -100, 100, EX, function(v) EX = v SaveData.EX = v DoSave() if EEnabled then ApplyEButton() end end)
    ESliders.Y = CreateSlider(contentE, "E Y", -100, 100, EY, function(v) EY = v SaveData.EY = v DoSave() if EEnabled then ApplyEButton() end end)
    ESliders.Size = CreateSlider(contentE, "E Size", 20, 80, ESize, function(v) ESize = v SaveData.ESize = v DoSave() if EEnabled then ApplyEButton() end end)
    for _, s in pairs(ESliders) do if s then s.Visible = EEnabled if not EEnabled then s.Size = UDim2.new(1, 0, 0, 0) end end end

    local boxC, contentC = CreateGroupbox(rightColH, "Button C")
    boxC.LayoutOrder = 5
    CreateToggle(contentC, "Enable C", CEnabled, function(state) CEnabled = state SaveData.CEnabled = state DoSave() ApplyCButton() AnimateSliders(CSliders, state) end)
    CSliders.X = CreateSlider(contentC, "C X", -100, 100, CX, function(v) CX = v SaveData.CX = v DoSave() if CEnabled then ApplyCButton() end end)
    CSliders.Y = CreateSlider(contentC, "C Y", -100, 100, CY, function(v) CY = v SaveData.CY = v DoSave() if CEnabled then ApplyCButton() end end)
    CSliders.Size = CreateSlider(contentC, "C Size", 20, 80, CSize, function(v) CSize = v SaveData.CSize = v DoSave() if CEnabled then ApplyCButton() end end)
    for _, s in pairs(CSliders) do if s then s.Visible = CEnabled if not CEnabled then s.Size = UDim2.new(1, 0, 0, 0) end end end

    getgenv().Eclipse_AnalogLoop = RunService.RenderStepped:Connect(function()
        if ThumbstickEnabled then ApplyThumbstick() end
        if JumpEnabled then ApplyJump() end
        ApplyEButton()
        ApplyCButton()
    end)

    getgenv().Eclipse_HookLoop = task.spawn(function()
        while true do
            local t = GetThumbstick()
            if t and not t:GetAttribute("EclipseHooked") then
                t:SetAttribute("EclipseHooked", true)
                t:GetPropertyChangedSignal("Position"):Connect(function()
                    if ThumbstickEnabled and not analogDragging then
                        ApplyThumbstick()
                    end
                end)
            end
            for _, key in ipairs({"E", "C"}) do
                local b = GetButtonByText(key)
                if b and not b:GetAttribute("EclipseECHooked") then
                    b:SetAttribute("EclipseECHooked", true)
                    b:GetPropertyChangedSignal("Position"):Connect(function()
                        if applyingEC then return end
                        task.wait(0.01)
                        if key == "E" then ApplyEButton() else ApplyCButton() end
                    end)
                    b:GetPropertyChangedSignal("Size"):Connect(function()
                        if applyingEC then return end
                        task.wait(0.01)
                        if key == "E" then ApplyEButton() else ApplyCButton() end
                    end)
                end
            end
            task.wait(0.5)
        end
    end)

    getgenv().Eclipse_JumpConn = player.PlayerGui.ChildAdded:Connect(function(child)
        if child.Name == "TouchGui" then
            task.wait(1)
            ApplyAll()
        elseif child.Name == "ContextActionGui" then
            task.wait(0.5) ApplyAll()
            if getgenv().Eclipse_ECHook then pcall(function() getgenv().Eclipse_ECHook:Disconnect() end) end
            getgenv().Eclipse_ECHook = child.DescendantAdded:Connect(function()
                task.wait(0.1)
                ApplyAll()
            end)
        end
    end)
    getgenv().Eclipse_JumpConn2 = player.CharacterAdded:Connect(function()
        task.wait(1) ApplyAll()
    end)

    task.delay(1, ApplyAll)
end

do
    local settingsPageH = pages["Advanced"]
    local TweenService = game:GetService("TweenService")
    local Players = game:GetService("Players")
    local LocalPlayer = Players.LocalPlayer
    local UserInputService = game:GetService("UserInputService")
    local RunService = game:GetService("RunService")
    local Player = LocalPlayer
    local Workspace = game:GetService("Workspace")

    for _,v in pairs(settingsPageH:GetChildren()) do
        if v:IsA("Frame") or v:IsA("UIListLayout") or v:IsA("UIPadding") then
            v:Destroy()
        end
    end

    local columnsH = Instance.new("Frame", settingsPageH)
    columnsH.Name = "ColumnsContainer"
    columnsH.Size = UDim2.new(1, 0, 1, 0)
    columnsH.BackgroundTransparency = 1

    local padding = Instance.new("UIPadding", columnsH)
    padding.PaddingTop = UDim.new(0, 10)
    padding.PaddingBottom = UDim.new(0, 10)
    padding.PaddingLeft = UDim.new(0, 10)
    padding.PaddingRight = UDim.new(0, 10)

    local leftColH = Instance.new("Frame", columnsH)
    leftColH.Name = "LeftColumn"
    leftColH.Size = UDim2.new(0.5, -10, 1, 0)
    leftColH.BackgroundTransparency = 1

    local leftList = Instance.new("UIListLayout", leftColH)
    leftList.Padding = UDim.new(0, 10)
    leftList.SortOrder = Enum.SortOrder.LayoutOrder

    local rightColH = Instance.new("Frame", columnsH)
    rightColH.Name = "RightColumn"
    rightColH.Size = UDim2.new(0.5, -10, 1, 0)
    rightColH.Position = UDim2.new(0.5, 10, 0, 0)
    rightColH.BackgroundTransparency = 1

    local rightList = Instance.new("UIListLayout", rightColH)
    rightList.Padding = UDim.new(0, 10)
    rightList.SortOrder = Enum.SortOrder.LayoutOrder

    local boxLeft, contentLeft = CreateGroupbox(leftColH, "Survivor")
    boxLeft.LayoutOrder = 1

    local boxMovement, contentMovement = CreateGroupbox(leftColH, "Character")
    boxMovement.LayoutOrder = 2

    local boxRight, contentRight = CreateGroupbox(rightColH, "Beast")
    boxRight.LayoutOrder = 1

    local function CreateSlider(parent, text, min, max, default, callback)
        local holder = Instance.new("Frame", parent)
        holder.Size = UDim2.new(1,0,0,40)
        holder.BackgroundTransparency = 1
        holder.ZIndex = 2
        Instance.new("UICorner", holder).CornerRadius = UDim.new(0,8)

        local label = Instance.new("TextLabel", holder)
        label.Size = UDim2.new(1,-50,0,20)
        label.Position = UDim2.new(0,15,0,5)
        label.BackgroundTransparency = 1
        label.Text = text
        label.Font = Enum.Font.GothamBold
        label.TextSize = 13
        label.TextColor3 = Color3.fromRGB(235,235,235)
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.ZIndex = 2

        local valueLabel = Instance.new("TextLabel", holder)
        valueLabel.Size = UDim2.new(0,40,0,20)
        valueLabel.Position = UDim2.new(1,-45,0,5)
        valueLabel.BackgroundTransparency = 1
        valueLabel.Text = tostring(default)
        valueLabel.Font = Enum.Font.GothamBold
        valueLabel.TextSize = 13
        valueLabel.TextColor3 = Color3.fromRGB(235,235,235)
        valueLabel.TextXAlignment = Enum.TextXAlignment.Right
        valueLabel.ZIndex = 2

        local bar = Instance.new("TextButton", holder)
        bar.Size = UDim2.new(1,-30,0,5)
        bar.Position = UDim2.new(0,15,0,28)
        bar.BackgroundColor3 = Color3.fromRGB(50,50,55)
        bar.BorderSizePixel = 0
        bar.Text = ""
        bar.AutoButtonColor = false
        bar.ZIndex = 2
        Instance.new("UICorner", bar).CornerRadius = UDim.new(0,3)

        local fill = Instance.new("Frame", bar)
        fill.Size = UDim2.new((default-min)/(max-min), 0, 1, 0)
        fill.BackgroundColor3 = Color3.fromRGB(255,255,255)
        fill.BorderSizePixel = 0
        fill.ZIndex = 3
        Instance.new("UICorner", fill).CornerRadius = UDim.new(0,3)

        local dragging = false
        local function update(inputX)
            local scale = math.clamp((inputX - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
            local value = math.floor(min + (max - min) * scale + 0.5)
            TweenService:Create(fill, TweenInfo.new(0.08), {Size = UDim2.new(scale, 0, 1, 0)}):Play()
            valueLabel.Text = tostring(value)
            callback(value)
        end
        bar.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                update(input.Position.X)
            end
        end)
        UserInputService.InputChanged:Connect(function(input)
            if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                update(input.Position.X)
            end
        end)
        UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = false
            end
        end)
    end

    local fatigueEnabled = false
    local fatigueDelay = 1.0
    local fatigueDuration = 2.0
    local fatigueSpeed = 3.4
    local fatigueConnection = nil
    local fatigueState = "idle"
    local fatigueTimer = 0
    local lastSpeedCheck = 0

    local function StartFatigueMonitoring()
        if fatigueConnection then fatigueConnection:Disconnect() end
        fatigueConnection = RunService.Heartbeat:Connect(function(dt)
            if not fatigueEnabled then 
                fatigueState = "idle" 
                fatigueTimer = 0 
                return 
            end
            
            local MyChar = LocalPlayer.Character
            if not MyChar then fatigueState = "idle" fatigueTimer = 0 return end
            local Humanoid = MyChar:FindFirstChild("Humanoid")
            local Beast = MyChar:FindFirstChild("BeastPowers")
            if not Humanoid or not Beast then fatigueState = "idle" fatigueTimer = 0 return end
            
            local currentSpeed = Humanoid.WalkSpeed
            fatigueTimer = fatigueTimer + dt

            if currentSpeed >= 16 and fatigueState == "idle" then
                fatigueState = "delay"
                fatigueTimer = 0
            end

            if fatigueState == "delay" then
                Humanoid.WalkSpeed = 20
                if fatigueTimer >= fatigueDelay then
                    fatigueState = "fatigued"
                    fatigueTimer = 0
                end

            elseif fatigueState == "fatigued" then
                Humanoid.WalkSpeed = fatigueSpeed
                if fatigueTimer >= fatigueDuration then
                    fatigueState = "idle"
                    fatigueTimer = 0
                end
            end

            if currentSpeed < 16 and fatigueState ~= "idle" then
                fatigueState = "idle"
                fatigueTimer = 0
            end
            if Humanoid.Health <= 0 then
                fatigueState = "idle"
                fatigueTimer = 0
            end
        end)
    end

    local function StopFatigueMonitoring()
        if fatigueConnection then fatigueConnection:Disconnect() fatigueConnection = nil end
        fatigueState = "idle" 
        fatigueTimer = 0
        local char = Player.Character
        if char and char:FindFirstChild("Humanoid") then 
            char.Humanoid.WalkSpeed = speedEnabled and speedValue or defaultSpeed 
        end
    end

    local beastUntie = false
    CreateToggle(contentLeft, "Beast Untie Player", false, function(state)
        beastUntie = state
        if state then
            local function ObterEventoMarreta()
                for _, player in pairs(Players:GetPlayers()) do
                    if player ~= LocalPlayer and player.Character and player.Character:FindFirstChild("Hammer") then
                        return player.Character:FindFirstChild("HammerEvent", true)
                    end
                end
                return nil
            end
            task.spawn(function()
                while beastUntie do
                    local eventoMarreta = ObterEventoMarreta()
                    if eventoMarreta and eventoMarreta:IsA("RemoteEvent") then
                        pcall(function() eventoMarreta:FireServer("HammerClick", true) end)
                    end
                    task.wait(0.1)
                end
            end)
        end
    end)

    local antiRagdoll = false
    CreateToggle(contentLeft, "Anti Ragdoll", false, function(state)
        antiRagdoll = state
        getgenv().AntiRagdollLigado = state
        if state then
            task.spawn(function()
                while getgenv().AntiRagdollLigado do
                    task.wait(0.1)
                    pcall(function()
                        local Character = LocalPlayer.Character
                        if not Character then return end
                        local Humanoid = Character:FindFirstChildWhichIsA("Humanoid")
                        if not Humanoid then return end
                        local Stats = LocalPlayer:FindFirstChild("TempPlayerStatsModule")
                        if Stats then
                            local Ragdoll = Stats:FindFirstChild("Ragdoll")
                            if Ragdoll and Ragdoll:IsA("BoolValue") and Ragdoll.Value then
                                Humanoid:SetStateEnabled(Enum.HumanoidStateType.Physics, false)
                                Humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
                                Humanoid:SetStateEnabled(Enum.HumanoidStateType.PlatformStanding, false)
                                Humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
                                Humanoid:ChangeState(Enum.HumanoidStateType.Running)
                            end
                        end
                    end)
                end
                pcall(function()
                    local Humanoid = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildWhichIsA("Humanoid")
                    if Humanoid then
                        Humanoid:SetStateEnabled(Enum.HumanoidStateType.Physics, true)
                        Humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, true)
                        Humanoid:SetStateEnabled(Enum.HumanoidStateType.PlatformStanding, true)
                    end
                end)
            end)
        end
    end)

    local slowBeast = false
    CreateToggle(contentLeft, "Slow Beast", false, function(state)
        slowBeast = state
        getgenv().SlowBeastLigado = state
        if state then
            local function ObterEventoMarretaao()
                for _, player in pairs(Players:GetPlayers()) do
                    if player ~= LocalPlayer and player.Character then
                        if player.Character:FindFirstChild("BeastPowers") then
                            return player.Character:FindFirstChild("PowersEvent", true)
                        end
                    end
                end
                return nil
            end
            task.spawn(function()
                while getgenv().SlowBeastLigado do
                    local eventoPoderes = ObterEventoMarretaao()
                    if eventoPoderes and eventoPoderes:IsA("RemoteEvent") then
                        pcall(function() eventoPoderes:FireServer("Jumped") end)
                    end
                    task.wait(0.1)
                end
            end)
        end
    end)

    local smartSlowBeast = false
    CreateToggle(contentLeft, "Slow Beast Runner", false, function(state)
        smartSlowBeast = state
        getgenv().SmartSlowBeastLigado = state
        if state then
            local energiaAnterior = 100
            local function ObterDadosDaFera()
                for _, player in ipairs(Players:GetPlayers()) do
                    if player ~= LocalPlayer and player.Character then
                        local beastPowers = player.Character:FindFirstChild("BeastPowers")
                        if beastPowers then
                            local powersEvent = player.Character:FindFirstChild("PowersEvent", true)
                            local staminaValue = beastPowers:FindFirstChildOfClass("NumberValue")
                            if powersEvent and staminaValue then
                                return powersEvent, staminaValue
                            end
                        end
                    end
                end
                return nil, nil
            end
            task.spawn(function()
                while getgenv().SmartSlowBeastLigado do
                    local eventoPoderes, valorStamina = ObterDadosDaFera()
                    if eventoPoderes and valorStamina then
                        local energiaAtual = valorStamina.Value
                        if energiaAtual < energiaAnterior then
                            pcall(function() eventoPoderes:FireServer("Jumped") end)
                        end
                        energiaAnterior = energiaAtual
                    else
                        energiaAnterior = 100
                    end
                    task.wait(0.1)
                end
            end)
        end
    end)

    local forceBeastInput = false
    CreateToggle(contentLeft, "Beast Ability", false, function(state)
        forceBeastInput = state
        if state then
            task.spawn(function()
                while forceBeastInput do
                    for _, plr in pairs(Players:GetPlayers()) do
                        local char = plr.Character
                        if char and char:FindFirstChild("BeastPowers") then
                            local event = char:FindFirstChild("PowersEvent", true)
                            if event then
                                pcall(function() event:FireServer("Input") end)
                                break
                            end
                        end
                    end
                    task.wait(0.5)
                end
            end)
        end
    end)

local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LocalPlayer = Players.LocalPlayer

local lastPower = nil
local powerConnection = nil

function Notify(title, text, duration)
    local gui = LocalPlayer:WaitForChild("PlayerGui"):FindFirstChild("EclipseUI") 
    
    if not gui then
        local screen = Instance.new("ScreenGui", LocalPlayer:WaitForChild("PlayerGui"))
        screen.Name = "EclipseBeast"
        gui = screen
    end

    duration = duration or 3

    local notify = Instance.new("Frame", gui)
    notify.Size = UDim2.new(0, 260, 0, 70)
    notify.AnchorPoint = Vector2.new(1, 1)
    notify.Position = UDim2.new(1, 300, 1, -25)
    notify.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    notify.BorderSizePixel = 0
    notify.ZIndex = 1000

    Instance.new("UICorner", notify).CornerRadius = UDim.new(0, 8)
    
    local stroke = Instance.new("UIStroke", notify)
    stroke.Color = Color3.fromRGB(60, 60, 60)
    stroke.Thickness = 1

    local icon = Instance.new("ImageLabel", notify)
    icon.Size = UDim2.new(0, 42, 0, 42)
    icon.Position = UDim2.new(0, 12, 0.5, -21)
    icon.BackgroundTransparency = 1
    icon.Image = "rbxassetid://123245923618767"

    local titleLabel = Instance.new("TextLabel", notify)
    titleLabel.Size = UDim2.new(1, -65, 0, 22)
    titleLabel.Position = UDim2.new(0, 60, 0, 10)
    titleLabel.BackgroundTransparency = 1
    titleLabel.Font = Enum.Font.GothamBold
    titleLabel.Text = title
    titleLabel.TextSize = 15
    titleLabel.TextColor3 = Color3.fromRGB(255,255,255)
    titleLabel.TextXAlignment = Enum.TextXAlignment.Left

    local textLabel = Instance.new("TextLabel", notify)
    textLabel.Size = UDim2.new(1, -65, 0, 18)
    textLabel.Position = UDim2.new(0, 60, 0, 34)
    textLabel.BackgroundTransparency = 1
    textLabel.Font = Enum.Font.GothamBold
    textLabel.Text = text
    textLabel.TextSize = 13
    textLabel.TextColor3 = Color3.fromRGB(180,180,180)
    textLabel.TextXAlignment = Enum.TextXAlignment.Left

    local barBg = Instance.new("Frame", notify)
    barBg.Size = UDim2.new(1, 0, 0, 3)
    barBg.Position = UDim2.new(0, 0, 1, -3)
    barBg.BackgroundColor3 = Color3.fromRGB(40,40,40)
    barBg.BorderSizePixel = 0

    local bar = Instance.new("Frame", barBg)
    bar.Size = UDim2.new(1, 0, 1, 0)
    bar.BackgroundColor3 = Color3.fromRGB(255,255,255)
    bar.BorderSizePixel = 0

    TweenService:Create(notify, TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {Position = UDim2.new(1, -20, 1, -25)}):Play()
    TweenService:Create(bar, TweenInfo.new(duration, Enum.EasingStyle.Linear), {Size = UDim2.new(0,0,1,0)}):Play()

    task.delay(duration, function()
        TweenService:Create(notify, TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.In), {Position = UDim2.new(1, 300, 1, -25)}):Play()
        task.wait(0.35)
        notify:Destroy()
    end)
end

CreateToggle(contentLeft, "Beast Power Notify", false, function(state)
    local CurrentPower = ReplicatedStorage:WaitForChild("CurrentPower")

    if state then
        if CurrentPower.Value and CurrentPower.Value ~= "" then
            task.wait(0.2)
            Notify("Current Beast", "Beast Power: "..tostring(CurrentPower.Value), 4)
            lastPower = CurrentPower.Value
        end

        powerConnection = CurrentPower.Changed:Connect(function(newVal)
            if not newVal or newVal == "" then return end
            if lastPower ~= newVal then
                Notify("Current Beast", "Beast Power: "..tostring(newVal), 4)
                lastPower = newVal
            end
        end)
    else
        if powerConnection then 
            powerConnection:Disconnect() 
            powerConnection = nil 
        end
        lastPower = nil
    end
end)

    local touchFlingEnabled = false
    CreateToggle(contentLeft, "Touch Fling", false, function(state)
        touchFlingEnabled = state
        _G.TouchFlingEnabled = state
        if state then
            task.spawn(function()
                local movel = 0.05
                while _G.TouchFlingEnabled do
                    RunService.Heartbeat:Wait()
                    local Character = Player.Character
                    local RootPart = Character and Character:FindFirstChild("HumanoidRootPart")
                    if RootPart then
                        local oldVel = RootPart.Velocity
                        RootPart.Velocity = (oldVel * 9e8) + Vector3.new(0, 9e8, 0)
                        RunService.RenderStepped:Wait()
                        if RootPart then RootPart.Velocity = oldVel end
                        RunService.Stepped:Wait()
                        if RootPart then
                            RootPart.Velocity = oldVel + Vector3.new(0, movel, 0)
                            movel = movel * -1
                        end
                    end
                end
            end)
        end
    end)

    local wallHopEnabled = false
    local isFlicking = false
    local lastFlickTime = 0
    local lastHitInstance = nil
    local Camera = workspace.CurrentCamera

    local function performVideoFlick()
        if isFlicking then return end
        isFlicking = true
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChild("Humanoid")
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hum or not hrp then isFlicking = false return end
        hum:ChangeState(Enum.HumanoidStateType.Jumping)
        hrp.Velocity = Vector3.new(hrp.Velocity.X, 50, hrp.Velocity.Z)
        local startCFrame = Camera.CFrame
        Camera.CFrame = startCFrame * CFrame.Angles(0, math.rad(180), 0)
        task.wait(0.01)
        Camera.CFrame = startCFrame
        isFlicking = false
    end

    RunService.Heartbeat:Connect(function()
        if not wallHopEnabled then return end
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp then return end
        local raycastParams = RaycastParams.new()
        raycastParams.FilterDescendantsInstances = {char}
        raycastParams.FilterType = Enum.RaycastFilterType.Exclude
        local result = workspace:Raycast(hrp.Position, Camera.CFrame.LookVector * 3, raycastParams)
        if result and result.Instance.CanCollide then
            if lastHitInstance and lastHitInstance ~= result.Instance then
                if tick() - lastFlickTime > 0.05 then
                    lastFlickTime = tick()
                    performVideoFlick()
                end
            end
            lastHitInstance = result.Instance
        else
            lastHitInstance = nil
        end
    end)

    CreateToggle(contentLeft, "Macro WallHop", false, function(state)
        wallHopEnabled = state
    end)

    local speedEnabled = false
    local speedValue = 16
    local defaultSpeed = 16
    _G.WalkSpeedConnection = nil

    CreateToggle(contentMovement, "Enable WalkSpeed", false, function(state)
        speedEnabled = state
        if state then
            local char = Player.Character
            if char and char:FindFirstChild("Humanoid") then char.Humanoid.WalkSpeed = speedValue end
            if _G.WalkSpeedConnection then _G.WalkSpeedConnection:Disconnect() end
            _G.WalkSpeedConnection = Player.CharacterAdded:Connect(function(char)
                char:WaitForChild("Humanoid").WalkSpeed = speedValue
            end)
        else
            if _G.WalkSpeedConnection then _G.WalkSpeedConnection:Disconnect() _G.WalkSpeedConnection = nil end
            local char = Player.Character
            if char and char:FindFirstChild("Humanoid") then char.Humanoid.WalkSpeed = defaultSpeed end
        end
    end)

    CreateSlider(contentMovement, "Walkspeed", 16, 50, 16, function(value)
        speedValue = value
        if speedEnabled then
            local char = Player.Character
            if char and char:FindFirstChild("Humanoid") then char.Humanoid.WalkSpeed = value end
        end
    end)

    CreateToggle(contentMovement, "Enable Fatigue", false, function(state)
        fatigueEnabled = state
        if state then StartFatigueMonitoring() else StopFatigueMonitoring() end
    end)
    CreateSlider(contentMovement, "Fatigue Delay", 0.1, 5, 1.0, function(value) fatigueDelay = value end)
    CreateSlider(contentMovement, "Fatigue Duration", 0.1, 5, 2.0, function(value) fatigueDuration = value end)
    CreateSlider(contentMovement, "Fatigue Speed", 1, 10, 3.4, function(value) fatigueBoostSpeed = value end)

    local jumpEnabled = false
    local jumpValue = 50
    local defaultJumpPower = nil
    local defaultUseJumpPower = nil
    local defaultJumpHeight = nil

    local function applyJump()
        local character = Player.Character
        if not character then return end
        local humanoid = character:FindFirstChild("Humanoid")
        if not humanoid then return end
        if defaultJumpPower == nil then
            defaultJumpPower = humanoid.JumpPower
            defaultUseJumpPower = humanoid.UseJumpPower
            defaultJumpHeight = humanoid.JumpHeight
        end
        if jumpEnabled then
            humanoid.UseJumpPower = true
            humanoid.JumpPower = jumpValue
        else
            humanoid.UseJumpPower = defaultUseJumpPower
            if defaultUseJumpPower then humanoid.JumpPower = defaultJumpPower else humanoid.JumpHeight = defaultJumpHeight end
        end
    end

    Player.CharacterAdded:Connect(function()
        task.wait(0.5)
        applyJump()
    end)

    CreateToggle(contentMovement, "Enable High Jump", false, function(state)
        jumpEnabled = state
        applyJump()
    end)

    CreateSlider(contentMovement, "Jump Power", 50, 200, 50, function(value)
        jumpValue = value
        if jumpEnabled then applyJump() end
    end)

local crawlBoostEnabled = false
    local crawlBoostSpeed = 22
    local crawlConnection = nil

    CreateToggle(contentMovement, "Enable Crawl", false, function(state)
        crawlBoostEnabled = state
        if state then
            if crawlConnection then crawlConnection:Disconnect() end
            crawlConnection = RunService.RenderStepped:Connect(function()
                local char = Player.Character
                local humanoid = char and char:FindFirstChildOfClass("Humanoid")
                if humanoid and crawlBoostEnabled then
                    local floorMaterial = humanoid.FloorMaterial
                    if floorMaterial ~= Enum.Material.Air then
                        if humanoid.WalkSpeed > 1 and humanoid.WalkSpeed < 11 then
                            humanoid.WalkSpeed = crawlBoostSpeed
                        end
                    end
                end
            end)
        else
            if crawlConnection then crawlConnection:Disconnect() crawlConnection = nil end
            local char = Player.Character
            local humanoid = char and char:FindFirstChildOfClass("Humanoid")
            if humanoid then
                if speedEnabled then humanoid.WalkSpeed = speedValue else humanoid.WalkSpeed = defaultSpeed end
            end
        end
    end)

    CreateSlider(contentMovement, "Crawl Speed", 16, 50, 22, function(value)
        crawlBoostSpeed = value
    end)

    local classicCamEnabled = false
    local classicCamConnection = nil
    local noclipEnabled = false
    local autoCrawlBeast = false
    local beastCrawlConnection = nil
    local CRAWL_BOOST_SPEED = 22
    local autoTie = false
    local tieRange = 15
    local autoPegarCorda = false
    local hitAura = false
    local hitRange = 50
    local hitbox = false
    local hideHitbox = false
    local hitboxX, hitboxY, hitboxZ = 5, 5, 5

    local autoHitBeast = false
    local autoHitRange = 10
    local autoHitDelay = 1.0
    local systemEnabled = false
    local hitCooldown = {}
    local jumpedUsed = {}
    local Hammer, SoundHitPlayer, SoundHitWall
    local normalAnim, hitAnim, animator, wallActive, hitAnimPlaying
    local Char = Player.Character
    local HRP = Char and Char:FindFirstChild("HumanoidRootPart")
    local Hum = Char and Char:FindFirstChildOfClass("Humanoid")

    local rayParams = RaycastParams.new()
    rayParams.FilterType = Enum.RaycastFilterType.Blacklist

    Player.CharacterAdded:Connect(function(c)
        Char = c
        HRP = c:WaitForChild("HumanoidRootPart")
        Hum = c:WaitForChild("Humanoid")
        animator = Hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", Hum)
        rayParams.FilterDescendantsInstances = {Char}
        table.clear(hitCooldown)
    end)

    if Char then
        animator = Hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", Hum)
        rayParams.FilterDescendantsInstances = {Char}
    end

    local function isBeast()
        return Char and Char:FindFirstChild("Hammer") and Char:FindFirstChild("BeastPowers")
    end
    local function fullStop()
        if SoundHitWall and SoundHitWall.IsPlaying then SoundHitWall:Stop() end
        if normalAnim and normalAnim.IsPlaying then normalAnim:Stop() end
        wallActive = false
        hitAnimPlaying = false
        table.clear(hitCooldown)
        table.clear(jumpedUsed)
    end
    local function loadBeastAssets()
        if not Char then return false end
        Hammer = Char:FindFirstChild("Hammer")
        if not Hammer then return false end
        local Handle = Hammer:FindFirstChild("Handle")
        if not Handle then return false end
        SoundHitPlayer = Handle:FindFirstChild("SoundHitPlayer")
        SoundHitWall = Handle:FindFirstChild("SoundHitWall")
        if SoundHitWall then SoundHitWall.Looped = true end
        local baseAnim = Hammer:FindFirstChildWhichIsA("Animation")
        if baseAnim then
            local anim = Instance.new("Animation")
            anim.AnimationId = baseAnim.AnimationId
            normalAnim = animator:LoadAnimation(anim)
            normalAnim.Looped = true
        end
        hitAnim = Hammer:FindFirstChild("HitPlayerAnimation")
        return true
    end
    local function playHitAnim()
        if hitAnimPlaying or not hitAnim then return end
        hitAnimPlaying = true
        if normalAnim and normalAnim.IsPlaying then normalAnim:Stop() end
        local track = animator:LoadAnimation(hitAnim)
        track:Play()
        track.Stopped:Once(function()
            hitAnimPlaying = false
            if normalAnim then normalAnim:Play() end
        end)
    end
    local function checkWall()
        if not HRP or not HRP.Parent then return end
        local result = Workspace:Raycast(HRP.Position, HRP.CFrame.LookVector * 2.5, rayParams)
        if result then
            if not wallActive then
                wallActive = true
                if normalAnim and not hitAnimPlaying then normalAnim:Play() end
                if SoundHitWall and not SoundHitWall.IsPlaying then SoundHitWall:Play() end
            end
        else
            if wallActive then
                wallActive = false
                if SoundHitWall and SoundHitWall.IsPlaying then SoundHitWall:Stop() end
            end
        end
    end
    local function isRagdoll(plr)
        local c = plr.Character
        if not c then return false end
        local h = c:FindFirstChildOfClass("Humanoid")
        return h and h.PlatformStand
    end
    local function getTargetsInRange()
        local targets = {}
        if not HRP then return targets end
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= Player and plr.Character then
                local root = plr.Character:FindFirstChild("HumanoidRootPart")
                local hum = plr.Character:FindFirstChildOfClass("Humanoid")
                if root and hum and hum.Health > 0 then
                    local dist = (HRP.Position - root.Position).Magnitude
                    if dist <= autoHitRange then
                        table.insert(targets, {player = plr, root = root})
                    end
                end
            end
        end
        return targets
    end

    RunService.Heartbeat:Connect(function()
        if not autoHitBeast or not isBeast() then
            if systemEnabled then systemEnabled = false fullStop() end
            return
        end
        if not systemEnabled then
            if loadBeastAssets() then systemEnabled = true else return end
        end
        if not HRP or not HRP.Parent then return end
        checkWall()
        local targets = getTargetsInRange()
        for _, data in ipairs(targets) do
            local plr = data.player
            local root = data.root
            if isRagdoll(plr) then
                if not jumpedUsed[plr] then
                    jumpedUsed[plr] = true
                    if Char:FindFirstChild("BeastPowers") and Char.BeastPowers:FindFirstChild("PowersEvent") then
                        Char.BeastPowers.PowersEvent:FireServer("Jumped")
                    end
                end
            else
                jumpedUsed[plr] = nil
                if not hitCooldown[plr] then
                    hitCooldown[plr] = true
                    if Hammer and Hammer:FindFirstChild("HammerEvent") then
                        Hammer.HammerEvent:FireServer("HammerHit", root)
                    end
                    if SoundHitPlayer then SoundHitPlayer:Play() end
                    playHitAnim()
                    task.delay(autoHitDelay, function() hitCooldown[plr] = nil end)
                end
            end
        end
    end)

    CreateToggle(contentRight, "Camera Mode", false, function(state)
        classicCamEnabled = state
        _G.CamDModeEnabled = state
        if state then
            if classicCamConnection then classicCamConnection:Disconnect() end
            classicCamConnection = task.spawn(function()
                while _G.CamDModeEnabled do
                    task.wait(0.2)
                    if Player.CameraMode ~= Enum.CameraMode.Classic then
                        Player.CameraMode = Enum.CameraMode.Classic
                    end
                end
            end)
        else
            if classicCamConnection then task.cancel(classicCamConnection) classicCamConnection = nil end
        end
    end)

    CreateToggle(contentRight, "Noclip", false, function(state) noclipEnabled = state end)
    CreateToggle(contentRight, "Auto Hit Beast", false, function(state) autoHitBeast = state end)
    CreateSlider(contentRight, "Auto Hit Range", 5, 10, 10, function(value) autoHitRange = value end)
    CreateSlider(contentRight, "Auto Hit Delay", 0.5, 1.5, 1.0, function(value) autoHitDelay = value end)

    CreateToggle(contentRight, "Crawl Beast", false, function(state)
        autoCrawlBeast = state
        if state then
            if beastCrawlConnection then beastCrawlConnection:Disconnect() end
            beastCrawlConnection = RunService.RenderStepped:Connect(function()
                local char = Player.Character
                local humanoid = char and char:FindFirstChildOfClass("Humanoid")
                if humanoid and autoCrawlBeast and char:FindFirstChild("BeastPowers") then
                    if humanoid.WalkSpeed > 1 and humanoid.WalkSpeed < 11 then
                        humanoid.WalkSpeed = CRAWL_BOOST_SPEED
                    end
                end
            end)
        else
            if beastCrawlConnection then beastCrawlConnection:Disconnect() beastCrawlConnection = nil end
        end
    end)

    CreateToggle(contentRight, "Auto Tie aura", false, function(state) autoTie = state end)
    CreateToggle(contentRight, "Auto Tie After Hit", false, function(state) autoPegarCorda = state end)
    CreateSlider(contentRight, "Auto Tie Range", 5, 50, 15, function(value) tieRange = value end)

    CreateToggle(contentRight, "Hit Aura", false, function(state) hitAura = state getgenv().HitAuraAtivo = state end)
    CreateSlider(contentRight, "Hit Aura Range", 5, 100, 50, function(value) hitRange = value end)

    CreateToggle(contentRight, "Enable Hitbox", false, function(state) hitbox = state end)
    CreateToggle(contentRight, "Hide Hitbox", false, function(state) hideHitbox = state end)
    CreateSlider(contentRight, "Hitbox X", 2, 10, 5, function(value) hitboxX = value end)
    CreateSlider(contentRight, "Hitbox Y", 2, 10, 5, function(value) hitboxY = value end)
    CreateSlider(contentRight, "Hitbox Z", 2, 10, 5, function(value) hitboxZ = value end)

    RunService.Stepped:Connect(function()
        if noclipEnabled then
            local char = Player.Character
            if char then
                for _, part in pairs(char:GetDescendants()) do
                    if part:IsA("BasePart") and part.CanCollide then part.CanCollide = false end
                end
            end
        end
    end)

    task.spawn(function()
        while true do
            task.wait(0.25)
            if autoTie then
                pcall(function()
                    local MeuPersonagem = LocalPlayer.Character
                    if not MeuPersonagem then return end
                    local MeuEventoMarreta = MeuPersonagem:FindFirstChild("HammerEvent", true)
                    local MinhaRaiz = MeuPersonagem:FindFirstChild("HumanoidRootPart")
                    if not MeuEventoMarreta or not MinhaRaiz then return end
                    for _, alvo in pairs(Players:GetPlayers()) do
                        if alvo ~= LocalPlayer and alvo.Character then
                            local Stats = alvo:FindFirstChild("TempPlayerStatsModule")
                            if Stats then
                                local alvoCaido = Stats:FindFirstChild("Ragdoll")
                                local alvoCapturado = Stats:FindFirstChild("Captured")
                                if alvoCaido and alvoCapturado and alvoCaido.Value == true and alvoCapturado.Value == false then
                                    local RaizAlvo = alvo.Character:FindFirstChild("HumanoidRootPart")
                                    if RaizAlvo and (RaizAlvo.Position - MinhaRaiz.Position).Magnitude <= tieRange then
                                        MeuEventoMarreta:FireServer("HammerTieUp", RaizAlvo, RaizAlvo.Position)
                                    end
                                end
                            end
                        end
                    end
                end)
            end
        end
    end)

    task.spawn(function()
        local JaAmarrados = {}
        while true do
            task.wait(0.2)
            if autoPegarCorda then
                pcall(function()
                    local MeuPersonagem = LocalPlayer.Character
                    if not MeuPersonagem then return end
                    local MeuEventoMarreta = MeuPersonagem:FindFirstChild("HammerEvent", true)
                    local MinhaRaiz = MeuPersonagem:FindFirstChild("HumanoidRootPart")
                    if not MeuEventoMarreta or not MinhaRaiz then return end
                    for _, alvo in pairs(Players:GetPlayers()) do
                        if alvo ~= LocalPlayer and alvo.Character then
                            local Stats = alvo:FindFirstChild("TempPlayerStatsModule")
                            if Stats then
                                local alvoCaido = Stats:FindFirstChild("Ragdoll")
                                local alvoCapturado = Stats:FindFirstChild("Captured")
                                if alvoCaido and alvoCapturado then
                                    if alvoCaido.Value == true and alvoCapturado.Value == false and not JaAmarrados[alvo.Name] then
                                        local RaizAlvo = alvo.Character:FindFirstChild("HumanoidRootPart")
                                        if RaizAlvo and (RaizAlvo.Position - MinhaRaiz.Position).Magnitude <= tieRange then
                                            MeuEventoMarreta:FireServer("HammerTieUp", RaizAlvo, RaizAlvo.Position)
                                            JaAmarrados[alvo.Name] = true
                                        end
                                    elseif alvoCaido.Value == false then
                                        JaAmarrados[alvo.Name] = false
                                    end
                                end
                            end
                        end
                    end
                end)
            end
        end
    end)

    local function getRoot(character)
        if not character then return nil end
        return character:FindFirstChild("HumanoidRootPart") or character:FindFirstChild("Torso") or character:FindFirstChild("UpperTorso")
    end

    task.spawn(function()
        while true do
            task.wait(0.15)
            if getgenv().HitAuraAtivo then
                pcall(function()
                    local meChar = LocalPlayer.Character
                    local meRoot = getRoot(meChar)
                    if not meChar or not meRoot then return end
                    local HammerEvent = meChar:FindFirstChild("HammerEvent", true)
                    if not HammerEvent then return end
                    for _, alvo in pairs(Players:GetPlayers()) do
                        if alvo ~= LocalPlayer then
                            local stats = alvo:FindFirstChild("TempPlayerStatsModule")
                            if stats then
                                local isRagdoll = stats:FindFirstChild("Ragdoll")
                                local isCaptured = stats:FindFirstChild("Captured")
                                if isRagdoll and isCaptured and not isRagdoll.Value and not isCaptured.Value then
                                    local alvoChar = alvo.Character
                                    local alvoRoot = getRoot(alvoChar)
                                    if alvoRoot and (alvoRoot.Position - meRoot.Position).Magnitude <= hitRange then
                                        HammerEvent:FireServer("HammerHit", alvoRoot)
                                    end
                                end
                            end
                        end
                    end
                end)
            end
        end
    end)

    local hitboxParts = {}
    RunService.Heartbeat:Connect(function()
        if hitbox then
            for _, player in pairs(Players:GetPlayers()) do
                if player ~= LocalPlayer and player.Character then
                    local root = player.Character:FindFirstChild("HumanoidRootPart")
                    if root then
                        if not hitboxParts[player] then
                            local box = Instance.new("Part")
                            box.Name = "HitboxVisual"
                            box.Anchored = true
                            box.CanCollide = false
                            box.CanQuery = false
                            box.CanTouch = false
                            box.Material = Enum.Material.Neon
                            box.Color = Color3.fromRGB(120, 120, 120)
                            box.Transparency = hideHitbox and 1 or 0.6
                            box.Parent = workspace
                            hitboxParts[player] = box
                        end
                        local box = hitboxParts[player]
                        box.Size = Vector3.new(hitboxX, hitboxY, hitboxZ)
                        box.CFrame = root.CFrame
                        box.Transparency = hideHitbox and 1 or 0.6
                    end
                end
            end
        else
            for player, box in pairs(hitboxParts) do
                if box then box:Destroy() end
                hitboxParts[player] = nil
            end
        end
    end)

    Players.PlayerRemoving:Connect(function(player)
        if hitboxParts[player] then
            hitboxParts[player]:Destroy()
            hitboxParts[player] = nil
        end
    end)
end

task.spawn(function()
    local Players = game:GetService("Players")
    local TweenService = game:GetService("TweenService")
    local UserInputService = game:GetService("UserInputService")
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local player = Players.LocalPlayer

    getgenv().FTF_Sounds = getgenv().FTF_Sounds or {
        FootstepVolume = 15,
        JumpVolume = 10,
        FallVolume = 10,
        MuteFootsteps = false,
        MuteJump = false,
        MuteFall = false,
        MuteHit = false,
        FootstepMinDist = 5,
        FootstepMaxDist = 400,
        FootstepRollOff = 1,
        SelectedFootsteps = "79392671800290",
        SelectedJump = "80853972291847",
        SelectedFall = "88947883822456",
        MusicVolume = 0.5,
        MusicId = "",
    }
    local S = getgenv().FTF_Sounds

    local FootstepVolume = S.FootstepVolume
    local JumpVolume = S.JumpVolume
    local FallVolume = S.FallVolume
    local MuteFootsteps = S.MuteFootsteps
    local MuteJump = S.MuteJump
    local MuteFall = S.MuteFall
    local MuteHit = S.MuteHit
    local FootstepMinDist = S.FootstepMinDist
    local FootstepMaxDist = S.FootstepMaxDist
    local FootstepRollOff = S.FootstepRollOff

    local DefaultSounds = { Footsteps = "79392671800290", Jump = "80853972291847", Fall = "88947883822456" }
    local SelectedSounds = { Footsteps = S.SelectedFootsteps, Jump = S.SelectedJump, Fall = S.SelectedFall }

    local function SyncGet()
        S.FootstepVolume = FootstepVolume
        S.JumpVolume = JumpVolume
        S.FallVolume = FallVolume
        S.MuteFootsteps = MuteFootsteps
        S.MuteJump = MuteJump
        S.MuteFall = MuteFall
        S.MuteHit = MuteHit
        S.FootstepMinDist = FootstepMinDist
        S.FootstepMaxDist = FootstepMaxDist
        S.FootstepRollOff = FootstepRollOff
        S.SelectedFootsteps = SelectedSounds.Footsteps
        S.SelectedJump = SelectedSounds.Jump
        S.SelectedFall = SelectedSounds.Fall
        if DoSave then pcall(DoSave) end
    end

    local settingsPageH = pages["Sounds"]
    for _,v in pairs(settingsPageH:GetChildren()) do
        if v:IsA("Frame") then v:Destroy() end
    end
    pcall(function()
        settingsPageH.AutomaticCanvasSize = Enum.AutomaticSize.Y
        settingsPageH.CanvasSize = UDim2.new(0, 0, 0, 0)
        settingsPageH.ScrollBarThickness = 3
    end)

    local columnsH = Instance.new("Frame", settingsPageH)
    columnsH.Name = "ColumnsContainer"
    columnsH.Size = UDim2.new(1, 0, 0, 0)
    columnsH.AutomaticSize = Enum.AutomaticSize.Y
    columnsH.BackgroundTransparency = 1
    local padding = Instance.new("UIPadding", columnsH)
    padding.PaddingTop = UDim.new(0, 10)
    padding.PaddingBottom = UDim.new(0, 10)
    padding.PaddingLeft = UDim.new(0, 10)
    padding.PaddingRight = UDim.new(0, 10)

    local leftColH = Instance.new("Frame", columnsH)
    leftColH.Name = "LeftColumn"
    leftColH.Size = UDim2.new(0.5, -10, 0, 0)
    leftColH.AutomaticSize = Enum.AutomaticSize.Y
    leftColH.BackgroundTransparency = 1
    local leftList = Instance.new("UIListLayout", leftColH)
    leftList.Padding = UDim.new(0, 10)
    leftList.SortOrder = Enum.SortOrder.LayoutOrder

    local rightColH = Instance.new("Frame", columnsH)
    rightColH.Name = "RightColumn"
    rightColH.Size = UDim2.new(0.5, -10, 0, 0)
    rightColH.AutomaticSize = Enum.AutomaticSize.Y
    rightColH.Position = UDim2.new(0.5, 10, 0, 0)
    rightColH.BackgroundTransparency = 1
    local rightList = Instance.new("UIListLayout", rightColH)
    rightList.Padding = UDim.new(0, 10)
    rightList.SortOrder = Enum.SortOrder.LayoutOrder

    local function GetType(name)
        name = name:lower()
        if name:find("run") or name:find("walk") or name:find("step") or name:find("foot") or name:find("running") then return "Footsteps" end
        if name:find("jump") then return "Jump" end
        if name:find("fall") or name:find("freefall") or name:find("land") then return "Fall" end
        return nil
    end

    local function ApplySoundIdGlobally(soundType, soundId)
        local newId = "rbxassetid://".. soundId
        for _, plr in pairs(Players:GetPlayers()) do
            if plr.Character then
                for _, obj in pairs(plr.Character:GetDescendants()) do
                    if obj:IsA("Sound") then
                        local t = GetType(obj.Name)
                        if t == soundType and obj.SoundId ~= newId then obj.SoundId = newId end
                    end
                end
            end
        end
    end

    local function UpdateAllSounds()
        pcall(function()
            for _, plr in pairs(Players:GetPlayers()) do
                if plr.Character then
                    local isMe = (plr == player)
                    for _, obj in pairs(plr.Character:GetDescendants()) do
                        if obj:IsA("Sound") then
                            local t = GetType(obj.Name)
                            if t then
                                pcall(function()
                                    if FootstepRollOff <= 0 then
                                        obj.RollOffMode = Enum.RollOffMode.Linear
                                    else
                                        obj.RollOffMode = Enum.RollOffMode.Inverse
                                    end
                                    obj.RollOffMinDistance = math.clamp(FootstepMinDist, 0, 20)
                                    local mult = 1 + (FootstepRollOff * 0.2)
                                    obj.RollOffMaxDistance = math.max(FootstepMaxDist * mult, 100)
                                end)

                                if t == "Footsteps" then
                                    obj.Volume = (MuteFootsteps and isMe) and 0 or (FootstepVolume / 10)
                                elseif t == "Jump" then
                                    obj.Volume = (MuteJump and isMe) and 0 or (JumpVolume / 10)
                                elseif t == "Fall" then
                                    obj.Volume = (MuteFall and isMe) and 0 or (FallVolume / 10)
                                end
                            end
                        end
                    end
                end
            end
        end)
    end

    local updateDebounce = false
    local function DebouncedUpdate()
        if updateDebounce then return end
        updateDebounce = true
        task.delay(0.2, function()
            updateDebounce = false
            UpdateAllSounds()
        end)
    end

    local function WatchCharacter(char)
        if not char then return end
        char.DescendantAdded:Connect(function(desc)
            if desc:IsA("Sound") then
                task.wait()
                DebouncedUpdate()
                local t = GetType(desc.Name)
                if t and SelectedSounds[t] then
                    local newId = "rbxassetid://".. SelectedSounds[t]
                    if desc.SoundId ~= newId then desc.SoundId = newId end
                end
            end
        end)
    end

    local watchedChars = {}
    local function WatchCharacterSafe(char)
        if not char or watchedChars[char] then return end
        watchedChars[char] = true
        WatchCharacter(char)
        char.AncestryChanged:Connect(function()
            if not char:IsDescendantOf(workspace) then
                watchedChars[char] = nil
            end
        end)
    end

    local function OnCharAdded(char)
        task.wait(1)
        ApplySoundIdGlobally("Footsteps", SelectedSounds.Footsteps)
        ApplySoundIdGlobally("Jump", SelectedSounds.Jump)
        ApplySoundIdGlobally("Fall", SelectedSounds.Fall)
        UpdateAllSounds()
        WatchCharacterSafe(char)
    end

    Players.PlayerAdded:Connect(function(plr)
        plr.CharacterAdded:Connect(OnCharAdded)
    end)
    for _, plr in pairs(Players:GetPlayers()) do
        if plr.Character then WatchCharacterSafe(plr.Character) end
        plr.CharacterAdded:Connect(OnCharAdded)
    end

    local function MuteHitSounds(obj)
        if not MuteHit then return end
        if obj:IsA("Sound") then
            local name = obj.Name:lower()
            if name:find("hit") or name:find("punch") or name:find("slash") or name:find("wall") then obj.Volume = 0 end
        end
    end
    workspace.DescendantAdded:Connect(MuteHitSounds)
    ReplicatedStorage.DescendantAdded:Connect(MuteHitSounds)
    if player.Character then UpdateAllSounds() WatchCharacterSafe(player.Character) end

    local sliders = {}
    local toggleSetters = {}

    local function CreateVolumeSlider(parent, text, min, max, default, callback)
        local holder = Instance.new("Frame", parent)
        holder.Size = UDim2.new(1,0,0,40)
        holder.BackgroundTransparency = 1
        holder.ZIndex = 2
        Instance.new("UICorner", holder).CornerRadius = UDim.new(0,8)
        local label = Instance.new("TextLabel", holder)
        label.Size = UDim2.new(1,-50,0,20)
        label.Position = UDim2.new(0,15,0,5)
        label.BackgroundTransparency = 1
        label.Text = text
        label.Font = Enum.Font.GothamBold
        label.TextSize = 13
        label.TextColor3 = Color3.fromRGB(235,235,235)
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.ZIndex = 2
        local valueLabel = Instance.new("TextLabel", holder)
        valueLabel.Size = UDim2.new(0,40,0,20)
        valueLabel.Position = UDim2.new(1,-45,0,5)
        valueLabel.BackgroundTransparency = 1
        valueLabel.Text = tostring(default)
        valueLabel.Font = Enum.Font.GothamBold
        valueLabel.TextSize = 13
        valueLabel.TextColor3 = Color3.fromRGB(235,235,235)
        valueLabel.TextXAlignment = Enum.TextXAlignment.Right
        valueLabel.ZIndex = 2
        local bar = Instance.new("TextButton", holder)
        bar.Size = UDim2.new(1,-30,0,5)
        bar.Position = UDim2.new(0,15,0,28)
        bar.BackgroundColor3 = Color3.fromRGB(50,50,55)
        bar.BorderSizePixel = 0
        bar.Text = ""
        bar.AutoButtonColor = false
        bar.ZIndex = 2
        Instance.new("UICorner", bar).CornerRadius = UDim.new(0,3)
        local fill = Instance.new("Frame", bar)
        fill.Size = UDim2.new((default-min)/(max-min), 0, 1, 0)
        fill.BackgroundColor3 = Color3.fromRGB(255,255,255)
        fill.BorderSizePixel = 0
        fill.ZIndex = 3
        Instance.new("UICorner", fill).CornerRadius = UDim.new(0,3)
        local dragging = false
        local function update(inputX)
            local scale = math.clamp((inputX - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
            local value
            if max <= 5 then
                value = math.floor((min + (max - min) * scale) * 100 + 0.5) / 100
            else
                value = math.floor((min + (max - min) * scale) + 0.5)
            end
            TweenService:Create(fill, TweenInfo.new(0.08), {Size = UDim2.new(scale, 0, 1, 0)}):Play()
            valueLabel.Text = tostring(value)
            callback(value)
            SyncGet()
        end
        bar.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = true update(input.Position.X) end
        end)
        UserInputService.InputChanged:Connect(function(input)
            if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then update(input.Position.X) end
        end)
        UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = false end
        end)
        local api = {SetValue = function(val)
            local scale = math.clamp((val - min) / (max - min), 0, 1)
            valueLabel.Text = tostring(val)
            fill.Size = UDim2.new(scale, 0, 1, 0)
            callback(val)
            SyncGet()
        end}
        sliders[text] = api
        return api
    end

    local ActiveButtons = {Footsteps = {}, Jump = {}, Fall = {}}
    local function CreateSoundButton(parent, text, soundType, soundId)
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, 0, 0, 28)
        btn.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
        btn.BackgroundTransparency = 0.5
        btn.Text = ""
        btn.AutoButtonColor = false
        btn.Parent = parent
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
        local stroke = Instance.new("UIStroke", btn)
        stroke.Color = Color3.fromRGB(90, 90, 90)
        stroke.Thickness = 1
        local label = Instance.new("TextLabel", btn)
        label.Size = UDim2.new(1, -10, 1, 0)
        label.Position = UDim2.new(0, 10, 0, 0)
        label.BackgroundTransparency = 1
        label.Text = text
        label.TextColor3 = Color3.fromRGB(220, 220, 220)
        label.Font = Enum.Font.GothamBold
        label.TextSize = 13
        label.TextXAlignment = Enum.TextXAlignment.Left
        local function UpdateVisual()
            local isActive = SelectedSounds[soundType] == soundId
            if isActive then
                TweenService:Create(btn, TweenInfo.new(0.15), { BackgroundColor3 = Color3.fromRGB(255, 255, 255), BackgroundTransparency = 0.1 }):Play()
                TweenService:Create(stroke, TweenInfo.new(0.15), { Color = Color3.fromRGB(255, 255, 255) }):Play()
                label.TextColor3 = Color3.fromRGB(0, 0, 0)
            else
                TweenService:Create(btn, TweenInfo.new(0.15), { BackgroundColor3 = Color3.fromRGB(30, 30, 30), BackgroundTransparency = 0.5 }):Play()
                TweenService:Create(stroke, TweenInfo.new(0.15), { Color = Color3.fromRGB(90, 90, 90) }):Play()
                label.TextColor3 = Color3.fromRGB(220, 220, 220)
            end
        end
        btn.MouseButton1Click:Connect(function()
            SelectedSounds[soundType] = soundId
            ApplySoundIdGlobally(soundType, soundId)
            UpdateAllSounds()
            for _, button in ipairs(ActiveButtons[soundType]) do button.UpdateVisual() end
            SyncGet()
        end)
        UpdateVisual()
        table.insert(ActiveButtons[soundType], {UpdateVisual = UpdateVisual})
        return btn
    end

    local function CreateResetButton(parent, text, callback)
        local btn = Instance.new("TextButton", parent)
        btn.Size = UDim2.new(1, 0, 0, 24)
        btn.BackgroundTransparency = 1
        btn.Text = text
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 13
        btn.TextColor3 = Color3.fromRGB(180,180,180)
        btn.AutoButtonColor = false
        btn.TextXAlignment = Enum.TextXAlignment.Left
        btn.Position = UDim2.new(0, 5, 0, 0)
        btn.MouseButton1Click:Connect(function()
            TweenService:Create(btn, TweenInfo.new(0.12), {TextColor3 = Color3.fromRGB(255,80,80)}):Play()
            task.wait(0.15)
            TweenService:Create(btn, TweenInfo.new(0.2), {TextColor3 = Color3.fromRGB(180,180,180)}):Play()
            if callback then callback() end
            SyncGet()
        end)
        return btn
    end

    local function CreateToggle(parent, text, default, callback)
        local toggleFrame = Instance.new("Frame", parent)
        toggleFrame.Size = UDim2.new(1, 0, 0, 22)
        toggleFrame.BackgroundTransparency = 1
        local label = Instance.new("TextLabel", toggleFrame)
        label.Size = UDim2.new(1, -50, 1, 0)
        label.BackgroundTransparency = 1
        label.Text = text
        label.Font = Enum.Font.GothamBold
        label.TextSize = 13
        label.TextColor3 = Color3.fromRGB(180, 180, 180)
        label.TextXAlignment = Enum.TextXAlignment.Left
        local toggle = Instance.new("TextButton", toggleFrame)
        toggle.Size = UDim2.new(0, 38, 0, 17)
        toggle.Position = UDim2.new(1, -40, 0.5, -9)
        toggle.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        toggle.BackgroundTransparency = default and 0 or 1
        toggle.Text = ""
        toggle.AutoButtonColor = false
        Instance.new("UICorner", toggle).CornerRadius = UDim.new(1, 0)
        local stroke = Instance.new("UIStroke", toggle)
        stroke.Color = default and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(100, 100, 100)
        stroke.Thickness = 1.5
        local circle = Instance.new("Frame", toggle)
        circle.Size = UDim2.new(0, 14, 0, 14)
        circle.Position = default and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7)
        circle.BackgroundColor3 = default and Color3.fromRGB(30, 30, 30) or Color3.fromRGB(220, 220, 220)
        circle.BorderSizePixel = 0
        Instance.new("UICorner", circle).CornerRadius = UDim.new(1, 0)
        local enabled = default
        local function SetState(state)
            enabled = state
            TweenService:Create(circle, TweenInfo.new(0.15, Enum.EasingStyle.Quad), { Position = enabled and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7), BackgroundColor3 = enabled and Color3.fromRGB(30, 30, 30) or Color3.fromRGB(220, 220, 220) }):Play()
            TweenService:Create(toggle, TweenInfo.new(0.15, Enum.EasingStyle.Quad), { BackgroundTransparency = enabled and 0 or 1, BackgroundColor3 = Color3.fromRGB(255, 255, 255) }):Play()
            TweenService:Create(stroke, TweenInfo.new(0.15), { Color = enabled and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(100, 100, 100) }):Play()
            if callback then callback(enabled) end
        end
        toggle.MouseButton1Click:Connect(function()
            SetState(not enabled)
            SyncGet()
        end)
        toggleSetters[text] = SetState
        return toggleFrame, SetState
    end

    local volumeBox, volumeContent = CreateGroupbox(leftColH, "Volume")
    volumeBox.LayoutOrder = 1
    local footstepSlider = CreateVolumeSlider(volumeContent, "FootSteps", 0, 100, FootstepVolume, function(v) FootstepVolume = v UpdateAllSounds() end)
    local jumpSlider = CreateVolumeSlider(volumeContent, "Jump", 0, 100, JumpVolume, function(v) JumpVolume = v UpdateAllSounds() end)
    local fallSlider = CreateVolumeSlider(volumeContent, "Fall", 0, 100, FallVolume, function(v) FallVolume = v UpdateAllSounds() end)
    CreateResetButton(volumeContent, "Reset Volumes", function()
        FootstepVolume = 15 JumpVolume = 10 FallVolume = 10
        footstepSlider.SetValue(15) jumpSlider.SetValue(10) fallSlider.SetValue(10) UpdateAllSounds()
    end)
    CreateResetButton(volumeContent, "Reset Sounds", function()
        SelectedSounds = {Footsteps = DefaultSounds.Footsteps, Jump = DefaultSounds.Jump, Fall = DefaultSounds.Fall}
        ApplySoundIdGlobally("Footsteps", DefaultSounds.Footsteps)
        ApplySoundIdGlobally("Jump", DefaultSounds.Jump)
        ApplySoundIdGlobally("Fall", DefaultSounds.Fall)
        UpdateAllSounds()
        for _, soundType in pairs({"Footsteps", "Jump", "Fall"}) do
            for _, button in ipairs(ActiveButtons[soundType]) do button.UpdateVisual() end
        end
    end)

    local muteBox, muteContent = CreateGroupbox(leftColH, "Mute System")
    muteBox.LayoutOrder = 2
    CreateToggle(muteContent, "Mute Your Footsteps", MuteFootsteps, function(s) MuteFootsteps = s UpdateAllSounds() end)
    CreateToggle(muteContent, "Mute Your Jump", MuteJump, function(s) MuteJump = s UpdateAllSounds() end)
    CreateToggle(muteContent, "Mute Your Fall", MuteFall, function(s) MuteFall = s UpdateAllSounds() end)
    CreateToggle(muteContent, "Mute Hit Sound", MuteHit, function(s) MuteHit = s end)

    local facilityCat, facilityContent = CreateGroupbox(leftColH, "Facility Gamer")
    facilityCat.LayoutOrder = 3
    CreateSoundButton(facilityContent, "FootSteps", "Footsteps", "131592620665625")
    CreateSoundButton(facilityContent, "Jump", "Jump", "89459688918065")

    local morcegoCat, morcegoContent = CreateGroupbox(leftColH, "Tio Morcego")
    morcegoCat.LayoutOrder = 4
    CreateSoundButton(morcegoContent, "FootSteps", "Footsteps", "97458293386939")
    CreateSoundButton(morcegoContent, "Jump", "Jump", "72503238596964")
    CreateSoundButton(morcegoContent, "Fall", "Fall", "83702883984130")

    local extrasCat, extrasContent = CreateGroupbox(leftColH, "Extras Jumps")
    extrasCat.LayoutOrder = 5
    CreateSoundButton(extrasContent, "Yusei Jump", "Jump", "119519595212440")
    CreateSoundButton(extrasContent, "Pew Jump", "Jump", "136299701781122")
    CreateSoundButton(extrasContent, "Sharingan Jump", "Jump", "118102230060662")
    CreateSoundButton(extrasContent, "Bubble Jump", "Jump", "129415490412106")
    CreateSoundButton(extrasContent, "RF Jump", "Jump", "80276851298640")

    local distBox, distContent = CreateGroupbox(rightColH, "Distância de Passos")
    distBox.LayoutOrder = 1
    local minDistSlider = CreateVolumeSlider(distContent, "Min Distância", 0, 20, FootstepMinDist, function(v) FootstepMinDist = v SyncGet() UpdateAllSounds() end)
    local maxDistSlider = CreateVolumeSlider(distContent, "Max Distância", 100, 1000, FootstepMaxDist, function(v) FootstepMaxDist = v SyncGet() UpdateAllSounds() end)
    local rollOffSlider = CreateVolumeSlider(distContent, "RollOff", 0, 5, FootstepRollOff, function(v) FootstepRollOff = v SyncGet() UpdateAllSounds() end)
    CreateResetButton(distContent, "Reset Distância", function()
        FootstepMinDist = 5 FootstepMaxDist = 400 FootstepRollOff = 1
        minDistSlider.SetValue(5) maxDistSlider.SetValue(400) rollOffSlider.SetValue(1) UpdateAllSounds()
    end)

    local musicBox, musicContent = CreateGroupbox(rightColH, "Music Player")
    musicBox.LayoutOrder = 2
    local musicSound = Instance.new("Sound", workspace)
    musicSound.Name = "MusicPlayerSound"
    musicSound.Looped = true
    musicSound.Volume = S.MusicVolume
    local musicPlaying = false
    local musicIdBox = nil
    local musicVolFill = nil
    local musicVolPercent = nil

    do
        local holder = Instance.new("Frame", musicContent)
        holder.Size = UDim2.new(1,0,0,45)
        holder.BackgroundColor3 = Color3.fromRGB(0,0,0)
        holder.BackgroundTransparency = 0.5
        holder.ZIndex = 2
        Instance.new("UICorner", holder).CornerRadius = UDim.new(0,8)
        local label = Instance.new("TextLabel", holder)
        label.Size = UDim2.new(1,-80,0,20)
        label.Position = UDim2.new(0,15,0,5)
        label.BackgroundTransparency = 1
        label.Text = "Music Volume"
        label.Font = Enum.Font.GothamBold
        label.TextSize = 13
        label.TextColor3 = Color3.fromRGB(235,235,235)
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.ZIndex = 2
        local volPercent = Instance.new("TextLabel", holder)
        musicVolPercent = volPercent
        volPercent.Size = UDim2.new(0,40,0,20)
        volPercent.Position = UDim2.new(1,-45,0,5)
        volPercent.BackgroundTransparency = 1
        volPercent.Text = math.floor(S.MusicVolume * 100).."%"
        volPercent.Font = Enum.Font.GothamBold
        volPercent.TextSize = 13
        volPercent.TextColor3 = Color3.fromRGB(235,235,235)
        volPercent.TextXAlignment = Enum.TextXAlignment.Right
        volPercent.ZIndex = 2
        local volBar = Instance.new("Frame", holder)
        volBar.Size = UDim2.new(1,-30,0,6)
        volBar.Position = UDim2.new(0,15,0,28)
        volBar.BackgroundColor3 = Color3.fromRGB(0,0,0)
        volBar.BorderSizePixel = 0
        volBar.ZIndex = 2
        Instance.new("UICorner", volBar).CornerRadius = UDim.new(0,3)
        local volFill = Instance.new("Frame", volBar)
        musicVolFill = volFill
        volFill.Size = UDim2.new(S.MusicVolume, 0, 1, 0)
        volFill.BackgroundColor3 = Color3.fromRGB(255,255,255)
        volFill.BorderSizePixel = 0
        volFill.ZIndex = 3
        Instance.new("UICorner", volFill).CornerRadius = UDim.new(0,3)
        local function updateVolume(inputPosX)
            local relativeX = math.clamp(inputPosX - volBar.AbsolutePosition.X, 0, volBar.AbsoluteSize.X)
            local scale = relativeX / volBar.AbsoluteSize.X
            TweenService:Create(volFill, TweenInfo.new(0.08), {Size = UDim2.new(scale, 0, 1, 0)}):Play()
            musicSound.Volume = scale
            volPercent.Text = math.floor(scale * 100).. "%"
            S.MusicVolume = scale
            if DoSave then pcall(DoSave) end
        end
        local isDragging = false
        local moveConnection, endConnection
        local function stopDragging()
            isDragging = false
            if moveConnection then moveConnection:Disconnect() moveConnection = nil end
            if endConnection then endConnection:Disconnect() endConnection = nil end
        end
        volBar.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                isDragging = true
                updateVolume(input.Position.X)
                moveConnection = UserInputService.InputChanged:Connect(function(input2)
                    if isDragging and (input2.UserInputType == Enum.UserInputType.MouseMovement or input2.UserInputType == Enum.UserInputType.Touch) then updateVolume(input2.Position.X) end
                end)
                endConnection = UserInputService.InputEnded:Connect(function(input2)
                    if input2.UserInputType == Enum.UserInputType.MouseButton1 or input2.UserInputType == Enum.UserInputType.Touch then stopDragging() end
                end)
            end
        end)
    end

    do
        local holder = Instance.new("Frame", musicContent)
        holder.Size = UDim2.new(1,0,0,32)
        holder.BackgroundTransparency = 1
        holder.ZIndex = 2
        local layout = Instance.new("UIListLayout", holder)
        layout.FillDirection = Enum.FillDirection.Horizontal
        layout.Padding = UDim.new(0, 8)
        local idBox = Instance.new("TextBox", holder)
        musicIdBox = idBox
        idBox.Size = UDim2.new(0.33, -5, 1, 0)
        idBox.PlaceholderText = "ID..."
        idBox.Text = S.MusicId or ""
        idBox.Font = Enum.Font.GothamBold
        idBox.TextSize = 12
        idBox.TextColor3 = Color3.fromRGB(255,255,255)
        idBox.PlaceholderColor3 = Color3.fromRGB(120,120,125)
        idBox.BackgroundColor3 = Color3.fromRGB(0,0,0)
        idBox.BackgroundTransparency = 0.5
        idBox.BorderSizePixel = 0
        idBox.ZIndex = 2
        idBox.TextXAlignment = Enum.TextXAlignment.Center
        Instance.new("UICorner", idBox).CornerRadius = UDim.new(0,6)
        local strokeId = Instance.new("UIStroke", idBox)
        strokeId.Color = Color3.fromRGB(80,80,85)
        strokeId.Thickness = 1
        idBox.FocusLost:Connect(function()
            S.MusicId = idBox.Text
            if DoSave then pcall(DoSave) end
        end)
        local dropdown = Instance.new("TextButton", holder)
        dropdown.Size = UDim2.new(0.33, -5, 1, 0)
        dropdown.Text = "Select"
        dropdown.Font = Enum.Font.GothamBold
        dropdown.TextSize = 12
        dropdown.TextColor3 = Color3.fromRGB(220,220,220)
        dropdown.BackgroundColor3 = Color3.fromRGB(0,0,0)
        dropdown.BackgroundTransparency = 0.5
        dropdown.BorderSizePixel = 0
        dropdown.AutoButtonColor = false
        dropdown.ZIndex = 2
        Instance.new("UICorner", dropdown).CornerRadius = UDim.new(0,6)
        local strokeDrop = Instance.new("UIStroke", dropdown)
        strokeDrop.Color = Color3.fromRGB(80,80,85)
        strokeDrop.Thickness = 1
        local dropdownList = Instance.new("ScrollingFrame", musicContent)
        dropdownList.Size = UDim2.new(1, 0, 0, 0)
        dropdownList.BackgroundColor3 = Color3.fromRGB(0,0,0)
        dropdownList.BorderSizePixel = 0
        dropdownList.Visible = false
        dropdownList.ZIndex = 10
        dropdownList.ScrollBarThickness = 3
        dropdownList.ScrollBarImageColor3 = Color3.fromRGB(255,255,255)
        dropdownList.AutomaticCanvasSize = Enum.AutomaticSize.Y
        Instance.new("UICorner", dropdownList).CornerRadius = UDim.new(0,6)
        local strokeList = Instance.new("UIStroke", dropdownList)
        strokeList.Color = Color3.fromRGB(70,70,75)
        local listLayout2 = Instance.new("UIListLayout", dropdownList)
        listLayout2.Padding = UDim.new(0,0)
        local isOpen = false
        local songs = {
            {"six seven","139780631670217"}, {"low cortisol","110919391228823"}, {"His Love","140684861805080"},
            {"7 years of trying","909647887628820"}, {"7 years","115598617339786"}, {"Never Alone","86404842974521"},
            {"its you","139010646759693"}, {"Ariana Grande","111795743730164"}, {"Montagem benção","140245756477343"},
            {"King Nasir Phonk","76650356472656"}, {"METAMORPHOSIS","15689451063"}, {"Sin Teen","121242950842428"},
        }
        for i, song in ipairs(songs) do
            local option = Instance.new("TextButton", dropdownList)
            option.Size = UDim2.new(1,0,0,30)
            option.BackgroundTransparency = 1
            option.Text = song[1]
            option.Font = Enum.Font.GothamBold
            option.TextSize = 12
            option.TextColor3 = Color3.fromRGB(180,180,185)
            option.BorderSizePixel = 0
            option.ZIndex = 11
            local line = Instance.new("Frame", option)
            line.Size = UDim2.new(1,-20,0,1)
            line.Position = UDim2.new(0,10,1,-1)
            line.BackgroundColor3 = Color3.fromRGB(45,45,50)
            line.BorderSizePixel = 0
            line.ZIndex = 11
            if i == #songs then line.Visible = false end
            option.MouseEnter:Connect(function() TweenService:Create(option, TweenInfo.new(0.1), {TextColor3 = Color3.fromRGB(255,255,255)}):Play() end)
            option.MouseLeave:Connect(function() TweenService:Create(option, TweenInfo.new(0.1), {TextColor3 = Color3.fromRGB(180,180,185)}):Play() end)
            option.MouseButton1Click:Connect(function()
                dropdown.Text = song[1]
                idBox.Text = song[2]
                S.MusicId = song[2]
                if DoSave then pcall(DoSave) end
                TweenService:Create(dropdownList, TweenInfo.new(0.12), {Size = UDim2.new(1,0,0,0)}):Play()
                task.wait(0.12)
                dropdownList.Visible = false
                isOpen = false
            end)
        end
        dropdown.MouseButton1Click:Connect(function()
            isOpen = not isOpen
            if isOpen then
                dropdownList.Visible = true
                TweenService:Create(dropdownList, TweenInfo.new(0.15), {Size = UDim2.new(1,0,0,150)}):Play()
            else
                TweenService:Create(dropdownList, TweenInfo.new(0.15), {Size = UDim2.new(1,0,0,0)}):Play()
                task.wait(0.15)
                dropdownList.Visible = false
            end
        end)
        local playBtn = Instance.new("TextButton", holder)
        playBtn.Size = UDim2.new(0.34, -5, 1, 0)
        playBtn.Text = ""
        playBtn.BackgroundColor3 = Color3.fromRGB(0,0,0)
        playBtn.BackgroundTransparency = 0.5
        playBtn.BorderSizePixel = 0
        playBtn.AutoButtonColor = false
        playBtn.ZIndex = 2
        Instance.new("UICorner", playBtn).CornerRadius = UDim.new(0,6)
        local strokePlay = Instance.new("UIStroke", playBtn)
        strokePlay.Color = Color3.fromRGB(80,80,85)
        strokePlay.Thickness = 1
        local playText = Instance.new("TextLabel", playBtn)
        playText.Size = UDim2.new(1,0,1,0)
        playText.Text = "Play"
        playText.Font = Enum.Font.GothamBold
        playText.TextSize = 13
        playText.TextColor3 = Color3.fromRGB(220,220,220)
        playText.BackgroundTransparency = 1
        playText.ZIndex = 3
        local function UpdatePlayVisual()
            if musicPlaying then
                TweenService:Create(playBtn, TweenInfo.new(0.15), {BackgroundColor3 = Color3.fromRGB(255,255,255), BackgroundTransparency = 0.1}):Play()
                TweenService:Create(strokePlay, TweenInfo.new(0.15), {Color = Color3.fromRGB(255,255,255)}):Play()
                playText.TextColor3 = Color3.fromRGB(0,0,0)
                playText.Text = "Stop"
            else
                TweenService:Create(playBtn, TweenInfo.new(0.15), {BackgroundColor3 = Color3.fromRGB(30,30,30), BackgroundTransparency = 0.5}):Play()
                TweenService:Create(strokePlay, TweenInfo.new(0.15), {Color = Color3.fromRGB(80,80,85)}):Play()
                playText.TextColor3 = Color3.fromRGB(220,220,220)
                playText.Text = "Play"
            end
        end
        playBtn.MouseButton1Click:Connect(function()
            if not musicPlaying then
                if idBox.Text ~= "" then
                    musicSound.SoundId = "rbxassetid://".. idBox.Text
                    musicSound:Play()
                    musicPlaying = true
                    UpdatePlayVisual()
                end
            else
                musicSound:Stop()
                musicPlaying = false
                UpdatePlayVisual()
            end
        end)
    end

    local noobCat, noobContent = CreateGroupbox(rightColH, "NoobTwoPointOh")
    noobCat.LayoutOrder = 3
    CreateSoundButton(noobContent, "FootSteps", "Footsteps", "110709356093026")
    CreateSoundButton(noobContent, "Jump", "Jump", "124276657634407")

    local fkpsCat, fkpsContent = CreateGroupbox(rightColH, "FKPS")
    fkpsCat.LayoutOrder = 4
    CreateSoundButton(fkpsContent, "FootSteps", "Footsteps", "97733831736820")
    CreateSoundButton(fkpsContent, "Jump", "Jump", "86031664547378")
    CreateSoundButton(fkpsContent, "Fall", "Fall", "78180192109919")
    
    local michaCat, michaContent = CreateGroupbox(rightColH, "Michael")
    michaCat.LayoutOrder = 4
    CreateSoundButton(michaContent, "FootSteps", "Footsteps", "116140177933689")
    CreateSoundButton(michaContent, "Jump", "Jump", "70420181848348")
    
    local drakCat, drakContent = CreateGroupbox(rightColH, "DraxynSoulx")
    drakCat.LayoutOrder = 4
    CreateSoundButton(drakContent, "FootSteps", "Footsteps", "130152479167305")
    CreateSoundButton(drakContent, "Jump", "Jump", "122238807601932")
    CreateSoundButton(drakContent, "Fall", "Fall", "71782790555091")

    getgenv().Eclipse_ApplySounds = function()
        local ns = getgenv().FTF_Sounds
        if not ns then return end
        FootstepVolume = ns.FootstepVolume
        JumpVolume = ns.JumpVolume
        FallVolume = ns.FallVolume
        MuteFootsteps = ns.MuteFootsteps
        MuteJump = ns.MuteJump
        MuteFall = ns.MuteFall
        MuteHit = ns.MuteHit
        FootstepMinDist = ns.FootstepMinDist
        FootstepMaxDist = ns.FootstepMaxDist
        FootstepRollOff = ns.FootstepRollOff
        SelectedSounds = { Footsteps = ns.SelectedFootsteps, Jump = ns.SelectedJump, Fall = ns.SelectedFall }
        if sliders["FootSteps"] then sliders["FootSteps"].SetValue(FootstepVolume) end
        if sliders["Jump"] then sliders["Jump"].SetValue(JumpVolume) end
        if sliders["Fall"] then sliders["Fall"].SetValue(FallVolume) end
        if sliders["Min Distância"] then sliders["Min Distância"].SetValue(FootstepMinDist) end
        if sliders["Max Distância"] then sliders["Max Distância"].SetValue(FootstepMaxDist) end
        if sliders["RollOff"] then sliders["RollOff"].SetValue(FootstepRollOff) end
        if toggleSetters["Mute Your Footsteps"] then toggleSetters["Mute Your Footsteps"](MuteFootsteps) end
        if toggleSetters["Mute Your Jump"] then toggleSetters["Mute Your Jump"](MuteJump) end
        if toggleSetters["Mute Your Fall"] then toggleSetters["Mute Your Fall"](MuteFall) end
        if toggleSetters["Mute Hit Sound"] then toggleSetters["Mute Hit Sound"](MuteHit) end
        for _, t in pairs({"Footsteps", "Jump", "Fall"}) do
            for _, b in ipairs(ActiveButtons[t]) do b.UpdateVisual() end
        end
        if musicSound then musicSound.Volume = ns.MusicVolume or 0.5 end
        if musicVolFill then musicVolFill.Size = UDim2.new(ns.MusicVolume or 0.5, 0, 1, 0) end
        if musicVolPercent then musicVolPercent.Text = math.floor((ns.MusicVolume or 0.5) * 100).. "%" end
        if musicIdBox then musicIdBox.Text = ns.MusicId or "" end
        ApplySoundIdGlobally("Footsteps", SelectedSounds.Footsteps)
        ApplySoundIdGlobally("Jump", SelectedSounds.Jump)
        ApplySoundIdGlobally("Fall", SelectedSounds.Fall)
        UpdateAllSounds()
    end

    task.wait(1)
    ApplySoundIdGlobally("Footsteps", SelectedSounds.Footsteps)
    ApplySoundIdGlobally("Jump", SelectedSounds.Jump)
    ApplySoundIdGlobally("Fall", SelectedSounds.Fall)
    UpdateAllSounds()
end)

do
    local TweenService = game:GetService("TweenService")
    local RunService = game:GetService("RunService")
    local Players = game:GetService("Players")
    local Lighting = game:GetService("Lighting")
    local AssetService = game:GetService("AssetService")

    local Player = Players.LocalPlayer
    local settingsPageP = pages["Visual Skins"]
    if not settingsPageP then return end

    settingsPageP:ClearAllChildren()
    settingsPageP.CanvasSize = UDim2.new(0, 0, 0, 0)
    settingsPageP.AutomaticCanvasSize = Enum.AutomaticSize.Y
    settingsPageP.ScrollBarThickness = 3
    settingsPageP.ClipsDescendants = false

    local listLayout = Instance.new("UIListLayout", settingsPageP)
    listLayout.Padding = UDim.new(0, 12)
    listLayout.SortOrder = Enum.SortOrder.LayoutOrder

    local padding = Instance.new("UIPadding", settingsPageP)
    padding.PaddingTop = UDim.new(0, 10)
    padding.PaddingLeft = UDim.new(0, 10)
    padding.PaddingRight = UDim.new(0, 10)
    padding.PaddingBottom = UDim.new(0, 10)

    local gui = settingsPageP:FindFirstAncestorOfClass("ScreenGui")

    local LUPA_ID = "rbxassetid://104986431790017"

    local notifyThread = nil
    local function Notify(msg)
        if not gui then return end
        local old = gui:FindFirstChild("SkinNotify")
        if old then old:Destroy() end
        if notifyThread then pcall(function() task.cancel(notifyThread) end) notifyThread = nil end
        local holder = Instance.new("Frame", gui)
        holder.Name = "SkinNotify"
        holder.Size = UDim2.new(0, 280, 0, 38)
        holder.Position = UDim2.new(0.5, -140, 0, -50)
        holder.BackgroundColor3 = Color3.fromRGB(10, 10, 10)
        holder.BackgroundTransparency = 0.15
        holder.BorderSizePixel = 0
        holder.ZIndex = 2000
        holder.ClipsDescendants = true
        Instance.new("UICorner", holder).CornerRadius = UDim.new(0, 8)
        local s = Instance.new("UIStroke", holder)
        s.Color = Color3.fromRGB(80, 80, 80)
        s.Thickness = 1
        local lbl = Instance.new("TextLabel", holder)
        lbl.Size = UDim2.new(1, -20, 1, 0)
        lbl.Position = UDim2.new(0, 10, 0, 0)
        lbl.BackgroundTransparency = 1
        lbl.Text = "" .. msg
        lbl.Font = Enum.Font.GothamBold
        lbl.TextSize = 13
        lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
        lbl.TextXAlignment = Enum.TextXAlignment.Center
        lbl.TextTruncate = Enum.TextTruncate.AtEnd
        lbl.ZIndex = 2001
        TweenService:Create(holder, TweenInfo.new(0.3, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {Position = UDim2.new(0.5, -140, 0, 20)}):Play()
        notifyThread = task.delay(2, function()
            notifyThread = nil
            if holder and holder.Parent then
                local t = TweenService:Create(holder, TweenInfo.new(0.3, Enum.EasingStyle.Quint, Enum.EasingDirection.In), {Position = UDim2.new(0.5, -140, 0, -50)})
                t:Play()
                t.Completed:Connect(function() if holder then holder:Destroy() end end)
            end
        end)
    end

    local function CreateTopInput(parent, placeholder)
        local holder = Instance.new("Frame", parent)
        holder.Size = UDim2.new(1,0,0,35)
        holder.BackgroundColor3 = Color3.fromRGB(0,0,0)
        holder.BackgroundTransparency = 0.45
        holder.BorderSizePixel = 0
        Instance.new("UICorner", holder).CornerRadius = UDim.new(0,6)
        local st = Instance.new("UIStroke", holder)
        st.Color = Color3.fromRGB(40,40,40)
        st.Thickness = 1
        local box = Instance.new("TextBox", holder)
        box.Size = UDim2.new(1,-40,1,0)
        box.Position = UDim2.new(0,10,0,0)
        box.BackgroundTransparency = 1
        box.Text = ""
        box.PlaceholderText = placeholder
        box.TextColor3 = Color3.fromRGB(220,220,220)
        box.PlaceholderColor3 = Color3.fromRGB(120,120,120)
        box.Font = Enum.Font.GothamBold
        box.TextSize = 13
        box.TextXAlignment = Enum.TextXAlignment.Left
        box.ClearTextOnFocus = false
        box.Focused:Connect(function() TweenService:Create(st, TweenInfo.new(0.2), {Color = Color3.fromRGB(120,120,120)}):Play() end)
        box.FocusLost:Connect(function() TweenService:Create(st, TweenInfo.new(0.2), {Color = Color3.fromRGB(40,40,40)}):Play() end)
        local icon = Instance.new("ImageButton", holder)
        icon.Name = "SearchIcon"
        icon.Size = UDim2.new(0,20,0,20)
        icon.Position = UDim2.new(1,-28,0.5,-10)
        icon.BackgroundTransparency = 1
        icon.Image = LUPA_ID
        icon.ImageColor3 = Color3.fromRGB(255,255,255)
        icon.ScaleType = Enum.ScaleType.Fit
        return box, icon
    end
    local function CreateTopCard(parent, text, imageUrl, cb)
        local btn = Instance.new("TextButton", parent)
        btn.BackgroundColor3 = Color3.fromRGB(6,6,6)
        btn.BackgroundTransparency = 0.45
        btn.BorderSizePixel = 0
        btn.Text = ""
        btn.AutoButtonColor = false
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0,6)
        local st = Instance.new("UIStroke", btn)
        st.Color = Color3.fromRGB(40,40,40)
        st.Thickness = 1
        if imageUrl and imageUrl ~= "" then
            local img = Instance.new("ImageLabel", btn)
            img.Size = UDim2.new(0,28,0,28)
            img.Position = UDim2.new(0,7,0.5,-14)
            img.BackgroundColor3 = Color3.fromRGB(30,30,30)
            img.BackgroundTransparency = 0.5
            img.Image = imageUrl
            img.BorderSizePixel = 0
            Instance.new("UICorner", img).CornerRadius = UDim.new(0,6)
        end
        local lbl = Instance.new("TextLabel", btn)
        lbl.Size = UDim2.new(1,-42,1,0)
        lbl.Position = UDim2.new(0,40,0,0)
        lbl.BackgroundTransparency = 1
        lbl.Text = text
        lbl.Font = Enum.Font.GothamBold
        lbl.TextSize = 11
        lbl.TextColor3 = Color3.fromRGB(220,220,220)
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.TextWrapped = true
        btn.MouseEnter:Connect(function() TweenService:Create(btn, TweenInfo.new(0.15), {BackgroundTransparency = 0.15}):Play() end)
        btn.MouseLeave:Connect(function() TweenService:Create(btn, TweenInfo.new(0.15), {BackgroundTransparency = 0.45}):Play() end)
        btn.MouseButton1Click:Connect(cb)
        return btn
    end
    local function CreateTopGrid(parent)
        local grid = Instance.new("Frame", parent)
        grid.Size = UDim2.new(1,0,0,0)
        grid.AutomaticSize = Enum.AutomaticSize.Y
        grid.BackgroundTransparency = 1
        local gl = Instance.new("UIGridLayout", grid)
        gl.CellSize = UDim2.new(0.5,-4,0,42)
        gl.CellPadding = UDim2.new(0,8,0,8)
        gl.SortOrder = Enum.SortOrder.LayoutOrder
        return grid
    end
    local function CreateTopToggle(parent, text, imageUrl, cb)
        local btn = CreateTopCard(parent, text, imageUrl, function() end)
        local on = false
        btn.MouseButton1Click:Connect(function() on = not on cb(on) end)
        return btn, function(v) on = v end
    end
    local function GroupIn(parent, title)
        local box = Instance.new("Frame", parent)
        box.Size = UDim2.new(1,0,0,0)
        box.AutomaticSize = Enum.AutomaticSize.Y
        box.BackgroundColor3 = Color3.fromRGB(0,0,0)
        box.BackgroundTransparency = 0.45
        box.BorderSizePixel = 0
        Instance.new("UICorner", box).CornerRadius = UDim.new(0,6)
        local st = Instance.new("UIStroke", box)
        st.Color = Color3.fromRGB(40,40,40)
        st.Thickness = 1
        local ll = Instance.new("UIListLayout", box)
        ll.SortOrder = Enum.SortOrder.LayoutOrder
        ll.Padding = UDim.new(0,8)
        local pd = Instance.new("UIPadding", box)
        pd.PaddingTop = UDim.new(0,8)
        pd.PaddingBottom = UDim.new(0,8)
        pd.PaddingLeft = UDim.new(0,10)
        pd.PaddingRight = UDim.new(0,10)
        local header = Instance.new("Frame", box)
        header.Size = UDim2.new(1,0,0,20)
        header.BackgroundTransparency = 1
        local lbl = Instance.new("TextLabel", header)
        lbl.Size = UDim2.new(1,0,1,0)
        lbl.BackgroundTransparency = 1
        lbl.Text = title
        lbl.Font = Enum.Font.GothamBold
        lbl.TextSize = 12
        lbl.TextColor3 = Color3.fromRGB(255,255,255)
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        local content = Instance.new("Frame", box)
        content.Size = UDim2.new(1,0,0,0)
        content.AutomaticSize = Enum.AutomaticSize.Y
        content.BackgroundTransparency = 1
        local cl = Instance.new("UIListLayout", content)
        cl.SortOrder = Enum.SortOrder.LayoutOrder
        cl.Padding = UDim.new(0,6)
        return content
    end

    local OriginalRightLegMesh = nil
    local CurrentLegBundle = nil
    local SavedHeadMesh = nil
    local SavedHeadFace = nil
    local SavedHeadTransparency = 0
    local HeadlessLoop = nil
    local HeadlessOn = false
    local RoyalOn = false
    local SetRoyalToggle = function() end
    local SetHeadlessToggle = function() end
    local SetLegTogglesReset = function() end
    local CacheAssets = {}
    local function GetAsset(id)
        if CacheAssets[id] then return CacheAssets[id]:Clone() end
        local ok, obj = pcall(function() return game:GetObjects("rbxassetid://"..tostring(id))[1] end)
        if ok and obj then CacheAssets[id] = obj return obj:Clone() end
        return nil
    end
    local function SaveOriginalLeg(char)
        if OriginalRightLegMesh then return end
        for _, v in ipairs(char:GetChildren()) do
            if v:IsA("CharacterMesh") and v.BodyPart == Enum.BodyPart.RightLeg then OriginalRightLegMesh = v:Clone() break end
        end
    end
    local function RemoveCurrentLeg(char)
        for _, v in ipairs(char:GetChildren()) do
            if v:IsA("CharacterMesh") and v.BodyPart == Enum.BodyPart.RightLeg then v:Destroy() end
        end
    end
    local function RestoreLeg(char)
        RemoveCurrentLeg(char)
        if OriginalRightLegMesh then OriginalRightLegMesh:Clone().Parent = char end
        CurrentLegBundle = nil
    end

    local function ClearAccessoryStates()
        local char = Player.Character
        if HeadlessLoop then HeadlessLoop:Disconnect() HeadlessLoop = nil end
        HeadlessOn = false
        SetHeadlessToggle(false)
        if char then
            local head = char:FindFirstChild("Head")
            if head then head.Transparency = 0 head.CanCollide = true end
        end
        SavedHeadMesh = nil
        SavedHeadFace = nil
        if char then
            for _, v in ipairs(char:GetChildren()) do
                if (v:IsA("Accessory") or v:IsA("Hat") or v:IsA("Tool")) and (v.Name == "RoyalScepter" or v.Name == "Royal Scepter") then v:Destroy() end
            end
        end
        RoyalOn = false
        SetRoyalToggle(false)
        OriginalRightLegMesh = nil
        CurrentLegBundle = nil
        SetLegTogglesReset()
        if getgenv().SkinFixLoop then getgenv().SkinFixLoop:Disconnect() getgenv().SkinFixLoop = nil end
    end

    local ApplyBundleFunc = function() end
    local ApplyLegOnlyFunc = function() end
    local ApplyAccessoryFunc = function() end
    local ApplyHeadlessFunc = function() end
    local ApplyRoyalBackFunc = function() end

    local top2Row = Instance.new("Frame", settingsPageP)
    top2Row.Size = UDim2.new(1,0,0,0)
    top2Row.AutomaticSize = Enum.AutomaticSize.Y
    top2Row.BackgroundTransparency = 1
    top2Row.LayoutOrder = 0
    local top2Layout = Instance.new("UIListLayout", top2Row)
    top2Layout.FillDirection = Enum.FillDirection.Horizontal
    top2Layout.Padding = UDim.new(0,12)
    top2Layout.SortOrder = Enum.SortOrder.LayoutOrder
    local leftTop = Instance.new("Frame", top2Row)
    leftTop.Size = UDim2.new(0.5,-6,0,0)
    leftTop.AutomaticSize = Enum.AutomaticSize.Y
    leftTop.BackgroundTransparency = 1
    local rightTop = Instance.new("Frame", top2Row)
    rightTop.Size = UDim2.new(0.5,-6,0,0)
    rightTop.AutomaticSize = Enum.AutomaticSize.Y
    rightTop.BackgroundTransparency = 1

    local bundleContent = GroupIn(leftTop, "Bundle Changer")
    local bundleBox, bundleIcon = CreateTopInput(bundleContent, "Bundle ID (Ex: 201)...")
    local function DoBundleSearch()
        local id = tonumber(bundleBox.Text)
        if not id then Notify("Insira um ID de Bundle válido.") return end
        Notify("Applying: Bundle " .. id)
        ApplyBundleFunc(id)
    end
    bundleBox.FocusLost:Connect(function(e) if e then DoBundleSearch() end end)
    bundleIcon.MouseButton1Click:Connect(DoBundleSearch)
    local bundleGrid = CreateTopGrid(bundleContent)
    for _, b in ipairs({
        {Name = "Headless", Id = 201}, {Name = "Korblox", Id = 192}, {Name = "Skeleton", Id = 295},
        {Name = "Ice General", Id = 194}, {Name = "Gnomo", Id = 652}, {Name = "Dr. Fia Tyfoid", Id = 512},
    }) do
        CreateTopCard(bundleGrid, b.Name, "rbxthumb://type=BundleThumbnail&id="..b.Id.."&w=150&h=150", function()
            Notify("Aplicando: Bundle " .. b.Name)
            ApplyBundleFunc(b.Id)
        end)
    end

    local accContent = GroupIn(rightTop, "Accessories Changer")
    local accBox, accIcon = CreateTopInput(accContent, "Asset/Accessory ID...")
    local function DoAccSearch()
        local id = tonumber(accBox.Text)
        if not id then Notify("Insira um ID de Ativo válido.") return end
        ApplyAccessoryFunc(id)
    end
    accBox.FocusLost:Connect(function(e) if e then DoAccSearch() end end)
    accIcon.MouseButton1Click:Connect(DoAccSearch)
    local accGrid = CreateTopGrid(accContent)
    local legState = { Korblox = false, SkeletonLeg = false, ZombieLeg = false }
    local legSetters = {}
    local function SetLegToggle(key, bundleId, legName, on)
        legState[key] = on
        if on then
            for k,_ in pairs(legState) do if k ~= key then legState[k] = false end end
            ApplyLegOnlyFunc(bundleId, legName)
        else
            local char = Player.Character
            if char then RestoreLeg(char) end
            Notify("Removido: " .. legName)
        end
    end
    SetLegTogglesReset = function()
        legState.Korblox = false legState.SkeletonLeg = false legState.ZombieLeg = false
        for _, s in pairs(legSetters) do s(false) end
    end
    local _, setH = CreateTopToggle(accGrid, "Headless", "rbxthumb://type=BundleThumbnail&id=201&w=150&h=150", function(s) ApplyHeadlessFunc(s) end)
    SetHeadlessToggle = setH
    local _, setK = CreateTopToggle(accGrid, "Korblox", "rbxthumb://type=Asset&id=93791173513996&w=150&h=150", function(s) SetLegToggle("Korblox", 192, "Korblox Leg", s) end)
    legSetters.Korblox = setK
    local _, setS = CreateTopToggle(accGrid, "Skeleton Leg", "rbxthumb://type=Asset&id=118599491782541&w=150&h=150", function(s) SetLegToggle("SkeletonLeg", 295, "Skeleton Leg", s) end)
    legSetters.SkeletonLeg = setS
    local _, setZ = CreateTopToggle(accGrid, "Zombie Leg", "rbxthumb://type=Asset&id=137720329950856&w=150&h=150", function(s) SetLegToggle("ZombieLeg", 291, "Zombie Leg", s) end)
    legSetters.ZombieLeg = setZ
    local _, setR = CreateTopToggle(accGrid, "Royal Scepter", "rbxthumb://type=Asset&id=123021068422074&w=150&h=150", function(s) ApplyRoyalBackFunc(s) end)
    SetRoyalToggle = setR
    CreateTopToggle(accGrid, "Mysterious Arrow", "rbxthumb://type=Asset&id=100766397788630&w=150&h=150", function(s) if s then ApplyAccessoryFunc(100766397788630) end end)

    local titleHolder = Instance.new("Frame", settingsPageP)
    titleHolder.Size = UDim2.new(1, 0, 0, 20)
    titleHolder.BackgroundTransparency = 1
    titleHolder.LayoutOrder = 1
    local title = Instance.new("TextLabel", titleHolder)
    title.Size = UDim2.new(0, 100, 1, 0)
    title.BackgroundTransparency = 1
    title.Text = "Skin Changer"
    title.Font = Enum.Font.GothamBold
    title.TextSize = 14
    title.TextColor3 = Color3.fromRGB(220,220,220)
    title.TextXAlignment = Enum.TextXAlignment.Left
    local line = Instance.new("Frame", titleHolder)
    line.Size = UDim2.new(1, -110, 0, 1)
    line.Position = UDim2.new(0, 110, 0.5, 0)
    line.BackgroundColor3 = Color3.fromRGB(60,60,60)
    line.BorderSizePixel = 0

    local topRow = Instance.new("Frame", settingsPageP)
    topRow.Size = UDim2.new(1, 0, 0, 36)
    topRow.BackgroundTransparency = 1
    topRow.LayoutOrder = 2
    topRow.ZIndex = 50
    topRow.ClipsDescendants = false
    local rowLayout = Instance.new("UIListLayout", topRow)
    rowLayout.FillDirection = Enum.FillDirection.Horizontal
    rowLayout.Padding = UDim.new(0, 8)
    rowLayout.SortOrder = Enum.SortOrder.LayoutOrder
    rowLayout.VerticalAlignment = Enum.VerticalAlignment.Center

    local dropdownContainer = Instance.new("Frame", topRow)
    dropdownContainer.Size = UDim2.new(0.5, -4, 0, 36)
    dropdownContainer.BackgroundTransparency = 1
    dropdownContainer.LayoutOrder = 1
    dropdownContainer.ZIndex = 50
    dropdownContainer.ClipsDescendants = false
    local targetHolder = Instance.new("Frame", dropdownContainer)
    targetHolder.Size = UDim2.new(1, 0, 0, 36)
    targetHolder.BackgroundColor3 = Color3.fromRGB(6,6,6)
    targetHolder.BackgroundTransparency = 0.65
    targetHolder.BorderSizePixel = 0
    targetHolder.ZIndex = 51
    Instance.new("UICorner", targetHolder).CornerRadius = UDim.new(0,8)
    local targetStroke = Instance.new("UIStroke", targetHolder)
    targetStroke.Color = Color3.fromRGB(50,50,50)
    local targetBtn = Instance.new("TextButton", targetHolder)
    targetBtn.Size = UDim2.new(1, 0, 1, 0)
    targetBtn.BackgroundTransparency = 1
    targetBtn.Text = "Target Player: Select..."
    targetBtn.Font = Enum.Font.GothamBold
    targetBtn.TextSize = 12
    targetBtn.TextColor3 = Color3.fromRGB(220,220,220)
    targetBtn.TextXAlignment = Enum.TextXAlignment.Left
    targetBtn.TextTruncate = Enum.TextTruncate.AtEnd
    targetBtn.ZIndex = 52
    local targetPadding = Instance.new("UIPadding", targetBtn)
    targetPadding.PaddingLeft = UDim.new(0, 10)
    targetPadding.PaddingRight = UDim.new(0, 24)
    local arrow = Instance.new("TextLabel", targetHolder)
    arrow.Size = UDim2.new(0, 20, 0, 20)
    arrow.BackgroundTransparency = 1
    arrow.Text = "v"
    arrow.Font = Enum.Font.GothamBold
    arrow.TextSize = 13
    arrow.TextColor3 = Color3.fromRGB(150,150,150)
    arrow.ZIndex = 52
    arrow.AnchorPoint = Vector2.new(0.5, 0.5)
    arrow.Position = UDim2.new(1, -14, 0.5, 0)
    local dropdownList = Instance.new("ScrollingFrame", dropdownContainer)
    dropdownList.Size = UDim2.new(1, 0, 0, 0)
    dropdownList.Position = UDim2.new(0, 0, 0, 40)
    dropdownList.BackgroundColor3 = Color3.fromRGB(10,10,10)
    dropdownList.BackgroundTransparency = 1
    dropdownList.BorderSizePixel = 0
    dropdownList.Visible = false
    dropdownList.ZIndex = 60
    dropdownList.ScrollBarThickness = 3
    dropdownList.CanvasSize = UDim2.new(0,0,0,0)
    dropdownList.AutomaticCanvasSize = Enum.AutomaticSize.Y
    dropdownList.ClipsDescendants = true
    Instance.new("UICorner", dropdownList).CornerRadius = UDim.new(0,8)
    local dropStroke = Instance.new("UIStroke", dropdownList)
    dropStroke.Color = Color3.fromRGB(50,50,50)
    dropStroke.Transparency = 1
    local dropLayout = Instance.new("UIListLayout", dropdownList)
    dropLayout.Padding = UDim.new(0, 2)
    dropLayout.SortOrder = Enum.SortOrder.LayoutOrder
    local dropPad = Instance.new("UIPadding", dropdownList)
    dropPad.PaddingTop = UDim.new(0, 4)
    dropPad.PaddingBottom = UDim.new(0, 4)
    dropPad.PaddingLeft = UDim.new(0, 4)
    dropPad.PaddingRight = UDim.new(0, 4)
    local dropdownOpen = false
    local animating = false

    local searchHolder = Instance.new("Frame", topRow)
    searchHolder.Size = UDim2.new(0.5, -4, 0, 36)
    searchHolder.BackgroundColor3 = Color3.fromRGB(6,6,6)
    searchHolder.BackgroundTransparency = 0.65
    searchHolder.BorderSizePixel = 0
    searchHolder.LayoutOrder = 2
    searchHolder.ZIndex = 5
    Instance.new("UICorner", searchHolder).CornerRadius = UDim.new(0,8)
    Instance.new("UIStroke", searchHolder).Color = Color3.fromRGB(50,50,50)
    local searchBox = Instance.new("TextBox", searchHolder)
    searchBox.Size = UDim2.new(1, -36, 1, 0)
    searchBox.Position = UDim2.new(0, 10, 0, 0)
    searchBox.BackgroundTransparency = 1
    searchBox.TextColor3 = Color3.fromRGB(220,220,220)
    searchBox.Font = Enum.Font.GothamBold
    searchBox.TextSize = 12
    searchBox.Text = ""
    searchBox.PlaceholderText = "Username..."
    searchBox.PlaceholderColor3 = Color3.fromRGB(120,120,120)
    searchBox.TextXAlignment = Enum.TextXAlignment.Left
    searchBox.ClearTextOnFocus = false
    local searchIcon = Instance.new("ImageButton", searchHolder)
    searchIcon.Name = "SearchIcon"
    searchIcon.Size = UDim2.new(0, 18, 0, 18)
    searchIcon.Position = UDim2.new(1, -26, 0.5, -9)
    searchIcon.BackgroundTransparency = 1
    searchIcon.Image = LUPA_ID
    searchIcon.ImageColor3 = Color3.fromRGB(255,255,255)
    searchIcon.ScaleType = Enum.ScaleType.Fit

    local resetHolder = Instance.new("Frame", settingsPageP)
    resetHolder.Size = UDim2.new(1, 0, 0, 36)
    resetHolder.BackgroundTransparency = 1
    resetHolder.LayoutOrder = 3
    resetHolder.ZIndex = 5
    local resetBtn = Instance.new("TextButton", resetHolder)
    resetBtn.Size = UDim2.new(1, 0, 1, 0)
    resetBtn.BackgroundColor3 = Color3.fromRGB(6,6,6)
    resetBtn.BackgroundTransparency = 0.65
    resetBtn.BorderSizePixel = 0
    resetBtn.Text = ""
    resetBtn.AutoButtonColor = false
    resetBtn.ZIndex = 6
    Instance.new("UICorner", resetBtn).CornerRadius = UDim.new(0, 8)
    local resetStroke = Instance.new("UIStroke", resetBtn)
    resetStroke.Color = Color3.fromRGB(50,50,50)
    resetStroke.Thickness = 1
    local resetLabel = Instance.new("TextLabel", resetBtn)
    resetLabel.Size = UDim2.new(1, 0, 1, 0)
    resetLabel.BackgroundTransparency = 1
    resetLabel.Text = "Reset Skin Character"
    resetLabel.Font = Enum.Font.GothamBold
    resetLabel.TextSize = 13
    resetLabel.TextColor3 = Color3.fromRGB(220,220,220)
    resetLabel.ZIndex = 7

    local skinGrid = Instance.new("Frame", settingsPageP)
    skinGrid.Size = UDim2.new(1, 0, 0, 0)
    skinGrid.AutomaticSize = Enum.AutomaticSize.Y
    skinGrid.BackgroundTransparency = 1
    skinGrid.LayoutOrder = 4
    skinGrid.ClipsDescendants = false
    skinGrid.ZIndex = 2
    local gridLayout = Instance.new("UIGridLayout", skinGrid)
    gridLayout.CellSize = UDim2.new(0.25, -4, 0, 50)
    gridLayout.CellPadding = UDim2.new(0, 5, 0, 5)
    gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
    gridLayout.FillDirectionMaxCells = 4

    if getgenv().SkinFixLoop then getgenv().SkinFixLoop:Disconnect() getgenv().SkinFixLoop = nil end
    getgenv().CurrentSkinUserId = 0
    getgenv().IsApplyingSkin = false
    getgenv().ApplyToken = 0

    local function SmartWeld(char, accessory)
        local handle = accessory:FindFirstChild("Handle")
        if not handle then return end
        handle.Anchored = false
        handle.CanCollide = false
        handle.Massless = true
        accessory.Parent = char
        local accAtt = handle:FindFirstChildWhichIsA("Attachment")
        if not accAtt then
            local weld = Instance.new("Weld")
            weld.Part0 = char:FindFirstChild("Head") or char:FindFirstChild("Torso")
            weld.Part1 = handle
            weld.C0 = CFrame.new(0, 0.5, 0)
            weld.Parent = handle
            return
        end
        local targetPart = char:FindFirstChild("Head")
        local charAtt = targetPart and targetPart:FindFirstChild(accAtt.Name)
        if not charAtt then
            targetPart = char:FindFirstChild("Torso")
            charAtt = targetPart and targetPart:FindFirstChild(accAtt.Name)
        end
        local weld = Instance.new("Weld")
        weld.Part1 = handle
        weld.Part0 = targetPart or char:FindFirstChild("Head")
        weld.C0 = charAtt and charAtt.CFrame or CFrame.new(0, 0.5, 0)
        weld.C1 = accAtt.CFrame
        weld.Parent = handle
    end
    local function WeldBack(char, accessory)
        local handle = accessory:FindFirstChild("Handle")
        if not handle then return end
        handle.Anchored = false
        handle.CanCollide = false
        handle.Massless = true
        accessory.Parent = char
        local torso = char:FindFirstChild("Torso")
        if not torso then return end
        local w = Instance.new("Weld")
        w.Part0 = torso
        w.Part1 = handle
        w.C0 = CFrame.new(0.25, -0.1, 0.6)
        w.C1 = CFrame.new(0, 0, 0) * CFrame.Angles(0, 0, math.rad(90))
        w.Parent = handle
    end
    local function StartFixLoop(char, colorTable, originalHeadTextureId)
        if getgenv().SkinFixLoop then getgenv().SkinFixLoop:Disconnect() end
        local lastCheck = 0
        getgenv().SkinFixLoop = RunService.Heartbeat:Connect(function()
            if tick() - lastCheck < 0.5 then return end
            lastCheck = tick()
            if not char or not char.Parent then
                if getgenv().SkinFixLoop then getgenv().SkinFixLoop:Disconnect() end
                return
            end
            if HeadlessOn then return end
            for partName, color in pairs(colorTable) do
                local part = char:FindFirstChild(partName)
                if part and part:IsA("BasePart") and part.Color ~= color then
                    part.Color = color
                    part.Material = Enum.Material.SmoothPlastic
                    if partName == "Head" then
                        local mesh = part:FindFirstChildOfClass("SpecialMesh")
                        if mesh then
                            if originalHeadTextureId ~= "" then
                                if mesh.TextureId ~= originalHeadTextureId then mesh.TextureId = originalHeadTextureId end
                            elseif mesh.TextureId ~= "" then mesh.TextureId = "" end
                        end
                    end
                end
            end
        end)
    end
    local function ApplyDesc(desc)
        local char = Player.Character
        if not char then return end
        local dummy = Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R6)
        dummy.Name = "AssetSource"
        dummy.Parent = nil
        task.wait(0.3)
        local realColors = { ["Head"] = desc.HeadColor, ["Torso"] = desc.TorsoColor, ["Left Arm"] = desc.LeftArmColor, ["Right Arm"] = desc.RightArmColor, ["Left Leg"] = desc.LeftLegColor, ["Right Leg"] = desc.RightLegColor }
        local targetHeadTexture = ""
        local dummyMesh = dummy.Head:FindFirstChildOfClass("SpecialMesh")
        if dummyMesh then targetHeadTexture = dummyMesh.TextureId end
        if char:FindFirstChild("Head") then char.Head.Transparency = 0 char.Head.CanCollide = true end
        for _, v in pairs(char:GetChildren()) do
            if v:IsA("Accessory") or v:IsA("Hat") or v:IsA("Shirt") or v:IsA("Pants") or v:IsA("ShirtGraphic") or v:IsA("CharacterMesh") or v:IsA("BodyColors") then v:Destroy() end
        end
        if char:FindFirstChild("Head") and char.Head:FindFirstChild("face") then char.Head.face:Destroy() end
        local myMesh = char.Head:FindFirstChildOfClass("SpecialMesh") or Instance.new("SpecialMesh", char.Head)
        if dummyMesh then
            myMesh.MeshType = dummyMesh.MeshType
            myMesh.MeshId = dummyMesh.MeshId
            myMesh.Scale = dummyMesh.Scale
            myMesh.TextureId = targetHeadTexture
        else
            myMesh.MeshType = Enum.MeshType.Head
            myMesh.Scale = Vector3.new(1.25, 1.25, 1.25)
            myMesh.TextureId = ""
        end
        myMesh.VertexColor = Vector3.new(1,1,1)
        for _, item in pairs(dummy:GetChildren()) do
            if item:IsA("CharacterMesh") or item:IsA("Shirt") or item:IsA("Pants") or item:IsA("ShirtGraphic") then item:Clone().Parent = char end
        end
        local faceDecal = Instance.new("Decal")
        faceDecal.Name = "face"
        local dummyFace = dummy.Head:FindFirstChild("face")
        faceDecal.Texture = dummyFace and dummyFace.Texture or (desc.Face > 0 and "rbxassetid://"..desc.Face or "rbxasset://textures/face.png")
        faceDecal.Parent = char.Head
        local newBC = Instance.new("BodyColors")
        newBC.HeadColor3 = desc.HeadColor
        newBC.TorsoColor3 = desc.TorsoColor
        newBC.LeftArmColor3 = desc.LeftArmColor
        newBC.RightArmColor3 = desc.RightArmColor
        newBC.LeftLegColor3 = desc.LeftLegColor
        newBC.RightLegColor3 = desc.RightLegColor
        newBC.Parent = char
        StartFixLoop(char, realColors, targetHeadTexture)
        for _, item in pairs(dummy:GetChildren()) do
            if item:IsA("Accessory") then SmartWeld(char, item:Clone()) end
        end
        dummy:Destroy()
    end
    local function TransformarSkin(userId, username)
        if getgenv().IsApplyingSkin then return end
        getgenv().ApplyToken = (getgenv().ApplyToken or 0) + 1
        local myToken = getgenv().ApplyToken
        getgenv().IsApplyingSkin = true
        getgenv().CurrentSkinUserId = -1
        local char = Player.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not char or not hum then getgenv().IsApplyingSkin = false return end
        ClearAccessoryStates()
        local success, desc = pcall(function() return Players:GetHumanoidDescriptionFromUserId(userId) end)
        if not success or not desc then getgenv().IsApplyingSkin = false Notify("Falha ao aplicar skin") return end
        if myToken ~= getgenv().ApplyToken then getgenv().IsApplyingSkin = false return end
        getgenv().CurrentSkinUserId = userId
        ApplyDesc(desc)
        task.wait(0.2)
        if myToken ~= getgenv().ApplyToken then getgenv().IsApplyingSkin = false return end
        getgenv().IsApplyingSkin = false
        Notify("Applied: Skin " .. (username or userId))
    end
    ApplyBundleFunc = function(bundleId)
        task.spawn(function()
            ClearAccessoryStates()
            local ok, details = pcall(function() return AssetService:GetBundleDetailsAsync(bundleId) end)
            if not ok or not details then Notify("Falha ao carregar bundle") return end
            local outfitDesc = nil
            for _, item in ipairs(details.Items) do
                if item.Type == "UserOutfit" then
                    local ok2, d2 = pcall(function() return Players:GetHumanoidDescriptionFromOutfitId(item.Id) end)
                    if ok2 and d2 then outfitDesc = d2 break end
                end
            end
            if not outfitDesc then Notify("Bundle sem outfit") return end
            ApplyDesc(outfitDesc)
            Notify("Applied: Bundle " .. tostring(bundleId))
        end)
    end
    ApplyLegOnlyFunc = function(bundleId, legName)
        task.spawn(function()
            local char = Player.Character
            if not char then return end
            SaveOriginalLeg(char)
            RemoveCurrentLeg(char)
            local ok, details = pcall(function() return AssetService:GetBundleDetailsAsync(bundleId) end)
            if not ok or not details then Notify("Falha ao carregar perna") RestoreLeg(char) return end
            local outfitDesc = nil
            for _, item in ipairs(details.Items) do
                if item.Type == "UserOutfit" then
                    local ok2, d2 = pcall(function() return Players:GetHumanoidDescriptionFromOutfitId(item.Id) end)
                    if ok2 and d2 then outfitDesc = d2 break end
                end
            end
            if not outfitDesc then Notify("Bundle sem outfit") RestoreLeg(char) return end
            local dummy = Players:CreateHumanoidModelFromDescription(outfitDesc, Enum.HumanoidRigType.R6)
            dummy.Name = "LegSource"
            dummy.Parent = workspace
            dummy:PivotTo(CFrame.new(0,-500,0))
            task.wait(0.4)
            local legMesh = nil
            for _, c in ipairs(dummy:GetChildren()) do
                if c:IsA("CharacterMesh") and c.BodyPart == Enum.BodyPart.RightLeg then legMesh = c break end
            end
            if legMesh then legMesh:Clone().Parent = char CurrentLegBundle = bundleId Notify("Applied: " .. (legName or "Perna"))
            else Notify("Perna não encontrada") RestoreLeg(char) end
            dummy:Destroy()
        end)
    end
    ApplyAccessoryFunc = function(id)
        local char = Player.Character
        if not char then return end
        local obj = GetAsset(id)
        if not obj then Notify("Failed to load item ID: " .. tostring(id)) return end
        if obj:IsA("Accessory") or obj:IsA("Hat") then SmartWeld(char, obj) Notify("Accessory Equipped!")
        elseif obj:IsA("Tool") then obj.Parent = char Notify("Tool Equipped!")
        else obj.Parent = char Notify("Accessory Equipped!") end
    end
    ApplyHeadlessFunc = function(on)
        HeadlessOn = on
        local char = Player.Character
        if not char then return end
        local head = char:FindFirstChild("Head")
        if not head then return end
        if on then
            SavedHeadTransparency = head.Transparency
            local mesh = head:FindFirstChildOfClass("SpecialMesh")
            if mesh and not SavedHeadMesh then SavedHeadMesh = mesh:Clone() end
            local face = head:FindFirstChild("face") or head:FindFirstChildOfClass("Decal")
            if face and not SavedHeadFace then SavedHeadFace = face:Clone() end
            if mesh then mesh:Destroy() end
            if face then face:Destroy() end
            head.Transparency = 1
            head.CanCollide = false
            if HeadlessLoop then HeadlessLoop:Disconnect() end
            HeadlessLoop = RunService.Heartbeat:Connect(function()
                if not HeadlessOn then return end
                if not char or not char.Parent or not head or not head.Parent then
                    if HeadlessLoop then HeadlessLoop:Disconnect() HeadlessLoop = nil end
                    return
                end
                if head.Transparency ~= 1 then head.Transparency = 1 end
                local f = head:FindFirstChild("face") or head:FindFirstChildOfClass("Decal")
                if f then f:Destroy() end
                local m = head:FindFirstChildOfClass("SpecialMesh")
                if m then m:Destroy() end
            end)
            Notify("Applied: Headless")
        else
            if HeadlessLoop then HeadlessLoop:Disconnect() HeadlessLoop = nil end
            head.Transparency = SavedHeadTransparency or 0
            head.CanCollide = true
            local mesh = head:FindFirstChildOfClass("SpecialMesh")
            if mesh then mesh:Destroy() end
            if SavedHeadMesh then SavedHeadMesh:Clone().Parent = head SavedHeadMesh = nil end
            local face = head:FindFirstChild("face") or head:FindFirstChildOfClass("Decal")
            if face then face:Destroy() end
            if SavedHeadFace then SavedHeadFace:Clone().Parent = head SavedHeadFace = nil end
            Notify("Removido: Headless")
        end
    end
    ApplyRoyalBackFunc = function(on)
        RoyalOn = on
        local char = Player.Character
        if not char then return end
        local function RemoveRoyal()
            for _, v in ipairs(char:GetChildren()) do
                if (v:IsA("Accessory") or v:IsA("Hat") or v:IsA("Tool")) and (v.Name == "RoyalScepter" or v.Name == "Royal Scepter") then v:Destroy() end
            end
        end
        if not on then RemoveRoyal() Notify("Removido: Royal Scepter") return end
        RemoveRoyal()
        local obj = GetAsset(123021068422074)
        if not obj then Notify("Failed to load Royal") return end
        obj.Name = "RoyalScepter"
        if obj:IsA("Accessory") or obj:IsA("Hat") then WeldBack(char, obj)
        elseif obj:IsA("Tool") then
            local handle = obj:FindFirstChild("Handle")
            if handle then
                obj.Parent = char
                handle.Anchored = false
                handle.CanCollide = false
                local torso = char:FindFirstChild("Torso")
                local w = Instance.new("Weld")
                w.Part0 = torso
                w.Part1 = handle
                w.C0 = CFrame.new(0.25, -0.1, 0.6)
                w.C1 = CFrame.new(0, 0, 0) * CFrame.Angles(0, 0, math.rad(90))
                w.Parent = handle
            else obj.Parent = char end
        else obj.Parent = char end
        Notify("Applied: Royal Scepter nas costas")
    end
    local function ShowSkinPopup(userId, username)
        local oldBlur = Lighting:FindFirstChild("SkinPopupBlur")
        if oldBlur then oldBlur:Destroy() end
        if gui:FindFirstChild("SkinPopupOverlay") then gui:FindFirstChild("SkinPopupOverlay"):Destroy() end
        local blur = Instance.new("BlurEffect")
        blur.Name = "SkinPopupBlur"
        blur.Size = 12
        blur.Parent = Lighting
        local overlay = Instance.new("Frame", gui)
        overlay.Name = "SkinPopupOverlay"
        overlay.Size = UDim2.new(1, 0, 1, 0)
        overlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
        overlay.BackgroundTransparency = 1
        overlay.ZIndex = 1000
        overlay.Active = true
        local popupFrame = Instance.new("Frame", overlay)
        popupFrame.Size = UDim2.new(0, 320, 0, 170)
        popupFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
        popupFrame.AnchorPoint = Vector2.new(0.5, 0.5)
        popupFrame.BackgroundColor3 = Color3.fromRGB(6, 6, 6)
        popupFrame.BackgroundTransparency = 0.05
        popupFrame.ZIndex = 1001
        Instance.new("UICorner", popupFrame).CornerRadius = UDim.new(0, 8)
        local popupStroke = Instance.new("UIStroke", popupFrame)
        popupStroke.Color = Color3.fromRGB(80, 80, 80)
        popupStroke.Thickness = 1
        local popupTitle = Instance.new("TextLabel", popupFrame)
        popupTitle.Size = UDim2.new(1, 0, 0, 40)
        popupTitle.BackgroundTransparency = 1
        popupTitle.Text = "SKIN FOUND"
        popupTitle.Font = Enum.Font.GothamBold
        popupTitle.TextSize = 15
        popupTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
        popupTitle.ZIndex = 1002
        local avatarImg = Instance.new("ImageLabel", popupFrame)
        avatarImg.Size = UDim2.new(0, 60, 0, 60)
        avatarImg.Position = UDim2.new(0, 25, 0, 50)
        avatarImg.BackgroundTransparency = 1
        avatarImg.Image = "https://www.roblox.com/headshot-thumbnail/image?userId="..userId.."&width=150&height=150&format=png"
        avatarImg.ZIndex = 1002
        Instance.new("UICorner", avatarImg).CornerRadius = UDim.new(0, 6)
        local nameLabel = Instance.new("TextLabel", popupFrame)
        nameLabel.Size = UDim2.new(1, -100, 0, 20)
        nameLabel.Position = UDim2.new(0, 95, 0, 70)
        nameLabel.BackgroundTransparency = 1
        nameLabel.Text = username
        nameLabel.Font = Enum.Font.GothamBold
        nameLabel.TextSize = 14
        nameLabel.TextColor3 = Color3.fromRGB(220, 220, 220)
        nameLabel.TextXAlignment = Enum.TextXAlignment.Left
        nameLabel.ZIndex = 1002
        local applyBtn = Instance.new("TextButton", popupFrame)
        applyBtn.Size = UDim2.new(0, 120, 0, 32)
        applyBtn.Position = UDim2.new(0, 25, 1, -50)
        applyBtn.BackgroundColor3 = Color3.fromRGB(235, 235, 235)
        applyBtn.Text = "Apply Skin"
        applyBtn.Font = Enum.Font.GothamBold
        applyBtn.TextSize = 13
        applyBtn.TextColor3 = Color3.fromRGB(0, 0, 0)
        applyBtn.ZIndex = 1003
        applyBtn.AutoButtonColor = false
        Instance.new("UICorner", applyBtn).CornerRadius = UDim.new(0, 6)
        local cancelBtn = Instance.new("TextButton", popupFrame)
        cancelBtn.Size = UDim2.new(0, 120, 0, 32)
        cancelBtn.Position = UDim2.new(1, -145, 1, -50)
        cancelBtn.BackgroundTransparency = 1
        cancelBtn.Text = "Cancel"
        cancelBtn.Font = Enum.Font.GothamBold
        cancelBtn.TextSize = 13
        cancelBtn.TextColor3 = Color3.fromRGB(255, 59, 59)
        cancelBtn.ZIndex = 1003
        cancelBtn.AutoButtonColor = false
        applyBtn.MouseButton1Click:Connect(function()
            blur:Destroy()
            overlay:Destroy()
            Notify("Applying: " .. username)
            TransformarSkin(userId, username)
        end)
        cancelBtn.MouseButton1Click:Connect(function() blur:Destroy() overlay:Destroy() end)
        applyBtn.MouseEnter:Connect(function() TweenService:Create(applyBtn, TweenInfo.new(0.1), {BackgroundColor3 = Color3.fromRGB(255, 255, 255)}):Play() end)
        applyBtn.MouseLeave:Connect(function() TweenService:Create(applyBtn, TweenInfo.new(0.1), {BackgroundColor3 = Color3.fromRGB(235, 235, 235)}):Play() end)
        cancelBtn.MouseEnter:Connect(function() TweenService:Create(cancelBtn, TweenInfo.new(0.1), {TextColor3 = Color3.fromRGB(255, 255, 255)}):Play() end)
        cancelBtn.MouseLeave:Connect(function() TweenService:Create(cancelBtn, TweenInfo.new(0.1), {TextColor3 = Color3.fromRGB(180, 180, 180)}):Play() end)
    end
    local function AnimatePlayerButtons()
        local delayCount = 0
        for _, c in pairs(dropdownList:GetChildren()) do
            if c:IsA("TextButton") then
                delayCount = delayCount + 1
                c.BackgroundTransparency = 1
                local lbl = c:FindFirstChildOfClass("TextLabel")
                if lbl then lbl.TextTransparency = 1 end
                local thumb = c:FindFirstChildOfClass("ImageLabel")
                if thumb then thumb.ImageTransparency = 1 end
                local idx = delayCount
                task.delay(idx * 0.03, function()
                    TweenService:Create(c, TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {BackgroundTransparency = 0.3}):Play()
                    if lbl then TweenService:Create(lbl, TweenInfo.new(0.25), {TextTransparency = 0}):Play() end
                    if thumb then TweenService:Create(thumb, TweenInfo.new(0.25), {ImageTransparency = 0}):Play() end
                end)
            end
        end
    end
    local function OpenDropdown()
        if animating then return end
        animating = true
        dropdownOpen = true
        dropdownList.Visible = true
        local qtd = math.min(math.max(#Players:GetPlayers()-1, 1), 5)
        local targetHeight = qtd * 34 + 8
        TweenService:Create(arrow, TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {Rotation = 180}):Play()
        TweenService:Create(targetStroke, TweenInfo.new(0.25), {Color = Color3.fromRGB(150,150,150)}):Play()
        TweenService:Create(dropdownList, TweenInfo.new(0.3, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
            Size = UDim2.new(1, 0, 0, targetHeight),
            BackgroundTransparency = 0.05,
            Position = UDim2.new(0, 0, 0, 40)
        }):Play()
        TweenService:Create(dropStroke, TweenInfo.new(0.3), {Transparency = 0}):Play()
        AnimatePlayerButtons()
        task.delay(0.3, function() animating = false end)
    end
    local function CloseDropdown(instant)
        if animating and not instant then return end
        dropdownOpen = false
        if instant then
            dropdownList.Visible = false
            dropdownList.Size = UDim2.new(1, 0, 0, 0)
            arrow.Rotation = 0
            return
        end
        animating = true
        TweenService:Create(arrow, TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {Rotation = 0}):Play()
        TweenService:Create(targetStroke, TweenInfo.new(0.25), {Color = Color3.fromRGB(50,50,50)}):Play()
        local tween = TweenService:Create(dropdownList, TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.In), {
            Size = UDim2.new(1, 0, 0, 0),
            BackgroundTransparency = 1
        })
        TweenService:Create(dropStroke, TweenInfo.new(0.22), {Transparency = 1}):Play()
        tween:Play()
        tween.Completed:Connect(function()
            dropdownList.Visible = false
            animating = false
        end)
    end
    local function RefreshPlayerList()
        for _, c in pairs(dropdownList:GetChildren()) do
            if c:IsA("TextButton") or c:IsA("TextLabel") then c:Destroy() end
        end
        local count = 0
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= Player then
                count = count + 1
                local btn = Instance.new("TextButton", dropdownList)
                btn.Size = UDim2.new(1, 0, 0, 32)
                btn.BackgroundColor3 = Color3.fromRGB(20,20,20)
                btn.BackgroundTransparency = 1
                btn.BorderSizePixel = 0
                btn.Text = ""
                btn.AutoButtonColor = false
                btn.ZIndex = 61
                Instance.new("UICorner", btn).CornerRadius = UDim.new(0,6)
                local thumb = Instance.new("ImageLabel", btn)
                thumb.Size = UDim2.new(0, 24, 0, 24)
                thumb.Position = UDim2.new(0, 6, 0.5, -12)
                thumb.BackgroundTransparency = 1
                thumb.Image = "https://www.roblox.com/headshot-thumbnail/image?userId="..plr.UserId.."&width=100&height=100&format=png"
                thumb.ImageTransparency = 1
                thumb.ZIndex = 62
                Instance.new("UICorner", thumb).CornerRadius = UDim.new(0,4)
                local lbl = Instance.new("TextLabel", btn)
                lbl.Size = UDim2.new(1, -40, 1, 0)
                lbl.Position = UDim2.new(0, 36, 0, 0)
                lbl.BackgroundTransparency = 1
                lbl.Text = plr.Name .. (plr.DisplayName ~= plr.Name and " ("..plr.DisplayName..")" or "")
                lbl.Font = Enum.Font.GothamBold
                lbl.TextSize = 12
                lbl.TextColor3 = Color3.fromRGB(220,220,220)
                lbl.TextTransparency = 1
                lbl.TextXAlignment = Enum.TextXAlignment.Left
                lbl.ZIndex = 62
                btn.MouseEnter:Connect(function() TweenService:Create(btn, TweenInfo.new(0.15), {BackgroundTransparency = 0.1}):Play() end)
                btn.MouseLeave:Connect(function() TweenService:Create(btn, TweenInfo.new(0.15), {BackgroundTransparency = 0.3}):Play() end)
                btn.MouseButton1Click:Connect(function()
                    targetBtn.Text = "Target: "..plr.Name
                    CloseDropdown()
                    ShowSkinPopup(plr.UserId, plr.Name)
                end)
            end
        end
        if count == 0 then
            local empty = Instance.new("TextLabel", dropdownList)
            empty.Size = UDim2.new(1, 0, 0, 32)
            empty.BackgroundTransparency = 1
            empty.Text = "Nenhum player"
            empty.Font = Enum.Font.GothamBold
            empty.TextSize = 12
            empty.TextColor3 = Color3.fromRGB(120,120,120)
            empty.ZIndex = 61
        end
    end
    targetBtn.MouseButton1Click:Connect(function()
        if dropdownOpen then CloseDropdown() else RefreshPlayerList() OpenDropdown() end
    end)
    targetBtn.MouseEnter:Connect(function() TweenService:Create(targetStroke, TweenInfo.new(0.2), {Color = Color3.fromRGB(100,100,100)}):Play() end)
    targetBtn.MouseLeave:Connect(function()
        if not dropdownOpen then TweenService:Create(targetStroke, TweenInfo.new(0.2), {Color = Color3.fromRGB(50,50,50)}):Play() end
    end)
    Players.PlayerAdded:Connect(function()
        if dropdownOpen then
            RefreshPlayerList()
            AnimatePlayerButtons()
            local qtd = math.min(math.max(#Players:GetPlayers()-1, 1), 5)
            TweenService:Create(dropdownList, TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {Size = UDim2.new(1, 0, 0, qtd * 34 + 8)}):Play()
        end
    end)
    Players.PlayerRemoving:Connect(function()
        if dropdownOpen then RefreshPlayerList() AnimatePlayerButtons() end
    end)
    local function searchUser()
        if searchBox.Text == "" then return end
        local success, userId = pcall(function() return Players:GetUserIdFromNameAsync(searchBox.Text) end)
        if success then ShowSkinPopup(userId, searchBox.Text) else Notify("User not found") end
    end
    searchBox.FocusLost:Connect(function(enter) if enter then searchUser() end end)
    searchIcon.MouseButton1Click:Connect(searchUser)
    local function ResetSkin()
        if getgenv().IsApplyingSkin then return end
        Notify("Applied: Reset Skin")
        TweenService:Create(resetBtn, TweenInfo.new(0.1), {BackgroundTransparency = 0.3}):Play()
        task.delay(0.1, function() TweenService:Create(resetBtn, TweenInfo.new(0.15), {BackgroundTransparency = 0.65}):Play() end)
        ClearAccessoryStates()
        getgenv().CurrentSkinUserId = -1
        targetBtn.Text = "Target Player: Select..."
        searchBox.Text = ""
        TransformarSkin(Player.UserId, Player.Name)
    end
    resetBtn.MouseButton1Click:Connect(ResetSkin)
    resetBtn.MouseEnter:Connect(function()
        TweenService:Create(resetBtn, TweenInfo.new(0.15), {BackgroundTransparency = 0.4}):Play()
        TweenService:Create(resetStroke, TweenInfo.new(0.15), {Color = Color3.fromRGB(100,100,100)}):Play()
    end)
    resetBtn.MouseLeave:Connect(function()
        TweenService:Create(resetBtn, TweenInfo.new(0.15), {BackgroundTransparency = 0.65}):Play()
        TweenService:Create(resetStroke, TweenInfo.new(0.15), {Color = Color3.fromRGB(50,50,50)}):Play()
    end)
    local skinList = {
        {name = "KayquezinXD", id = 7445816356},
        {name = "Foxygaimar", id = 534577197},
        {name = "Meshew", id = 471532382},
        {name = "nathanserafas12", id = 1154255704},
        {name = "Baydiina", id = 2468610502},
        {name = "1Pexssz", id = 3255132752},
        {name = "LastWeekM", id = 10499617173},
        {name = "Vaultzinx", id = 9927926742},
        {name = "fleepkkj", id = 7469923945},
        {name = "Markzinh0", id = 5390545482},
        {name = "Luan21leo", id = 2200270213},
        {name = "Sleep01101011", id = 9629354365},
        {name = "aniiltw", id = 2029152623},
        {name = "dimeyuri", id = 1023942107},
        {name = "Surimiva", id = 10380062125},
        {name = "Krizzenxdev1ce", id = 10726477156},
        {name = "y_avriix", id = 10288333128},
        {name = "nyviima", id = 9264913030},
        {name = "Luufyzinho0", id = 3386809191},
        {name = "Frecxy_Angels", id = 3923504748},
        {name = "GabrielMasterPlay2", id = 10745780794},
        {name = "Znerx3ys", id = 708884161},
        {name = "eduttk7", id = 5801621121},
        {name = "TryNotToRage", id = 10279120783},
        {name = "DraxynSoulx", id = 2396362636},
        {name = "Gaie_VR", id = 1244277839},
        {name = "totallyvelez", id = 3597977804},
        {name = "steik00s", id = 4644831551},
        {name = "1Dxqzz", id = 2425366002},
        {name = "Guime_blox", id = 2633091297},
        {name = "Mwaiconn", id = 3948962607},
    }
    for i, skin in ipairs(skinList) do
        local card = Instance.new("TextButton", skinGrid)
        card.BackgroundColor3 = Color3.fromRGB(6,6,6)
        card.BackgroundTransparency = 0.6
        card.BorderSizePixel = 0
        card.Text = ""
        card.AutoButtonColor = false
        card.LayoutOrder = i
        card.ClipsDescendants = true
        card.ZIndex = 2
        Instance.new("UICorner", card).CornerRadius = UDim.new(0,6)
        local thumb = Instance.new("ImageLabel", card)
        thumb.Size = UDim2.new(0, 32, 0, 32)
        thumb.Position = UDim2.new(0, 8, 0.5, -16)
        thumb.BackgroundTransparency = 1
        thumb.Image = "https://www.roblox.com/headshot-thumbnail/image?userId="..skin.id.."&width=150&height=150&format=png"
        thumb.ZIndex = 1
        Instance.new("UICorner", thumb).CornerRadius = UDim.new(0,4)
        local nameLabel = Instance.new("TextLabel", card)
        nameLabel.Size = UDim2.new(1, -48, 1, 0)
        nameLabel.Position = UDim2.new(0, 45, 0, 0)
        nameLabel.BackgroundTransparency = 1
        nameLabel.Text = skin.name
        nameLabel.Font = Enum.Font.GothamBold
        nameLabel.TextSize = 11
        nameLabel.TextColor3 = Color3.fromRGB(220,220,220)
        nameLabel.TextWrapped = true
        nameLabel.TextXAlignment = Enum.TextXAlignment.Left
        nameLabel.TextYAlignment = Enum.TextYAlignment.Center
        nameLabel.ZIndex = 1
        card.MouseButton1Click:Connect(function()
            if getgenv().IsApplyingSkin then return end
            TweenService:Create(card, TweenInfo.new(0.05), {BackgroundTransparency = 0.1}):Play()
            task.wait(0.05)
            TweenService:Create(card, TweenInfo.new(0.05), {BackgroundTransparency = 0.3}):Play()
            ShowSkinPopup(skin.id, skin.name)
        end)
        card.MouseEnter:Connect(function() TweenService:Create(card, TweenInfo.new(0.15), {BackgroundTransparency = 0.15}):Play() end)
        card.MouseLeave:Connect(function() TweenService:Create(card, TweenInfo.new(0.15), {BackgroundTransparency = 0.3}):Play() end)
    end
end

do
    local settingsPageH = pages["Teleport"]
    local TweenService = game:GetService("TweenService")

    for _,v in pairs(settingsPageH:GetChildren()) do
        if v:IsA("Frame") then v:Destroy() end
    end

    local mainHolder = Instance.new("Frame", settingsPageH)
    mainHolder.Size = UDim2.new(1, 0, 0, 0)
    mainHolder.AutomaticSize = Enum.AutomaticSize.Y
    mainHolder.BackgroundTransparency = 1
    Instance.new("UIListLayout", mainHolder).Padding = UDim.new(0, 10)
    Instance.new("UIPadding", mainHolder).PaddingTop = UDim.new(0, 10)

    local Players = game:GetService("Players")
    local Player = Players.LocalPlayer
    local TeleportService = game:GetService("TeleportService")

    local function getBeast()
        for _,v in pairs(Players:GetPlayers()) do
            local stats = v:FindFirstChild("TempPlayerStatsModule")
            if stats and stats:FindFirstChild("IsBeast") and stats.IsBeast.Value then
                return v
            end
        end
    end

    local function teleportTo(cf)
        if Player.Character and Player.Character:FindFirstChild("HumanoidRootPart") then
            Player.Character.HumanoidRootPart.CFrame = cf + Vector3.new(0, 3, 0)
        end
    end

    local function getPCs()
        local pcs = {}
        for _,v in pairs(workspace:GetDescendants()) do
            if v.Name == "ComputerTable" and v:FindFirstChild("Screen") then
                table.insert(pcs, v)
            end
        end
        return pcs
    end

    local function getDoors()
        local doors = {}
        for _,v in pairs(workspace:GetDescendants()) do
            if v.Name == "ExitDoor" and v:FindFirstChild("Door") then
                table.insert(doors, v)
            end
        end
        return doors
    end

    local function getFreezepods()
        local pods = {}
        for _,v in pairs(workspace:GetDescendants()) do
            if v.Name == "FreezePod" then
                table.insert(pods, v)
            end
        end
        return pods
    end

    local function getMapPoints(name)
        for _,v in pairs(workspace:GetDescendants()) do
            if v.Name:lower():find(name:lower()) and v:IsA("BasePart") then
                return v
            end
        end
    end

    local function CreateButton(parent, text, callback)
        local btn = Instance.new("TextButton", parent)
        btn.Size = UDim2.new(1, -10, 0, 32)
        btn.BackgroundTransparency = 1
        btn.Text = text
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 13
        btn.TextColor3 = Color3.fromRGB(220, 220, 220)
        btn.TextXAlignment = Enum.TextXAlignment.Left
        btn.BorderSizePixel = 0

        local originalColor = btn.TextColor3

        btn.MouseButton1Click:Connect(function()
            TweenService:Create(btn, TweenInfo.new(0.08), {TextColor3 = Color3.fromRGB(255,255,255)}):Play()
            task.delay(0.08, function()
                TweenService:Create(btn, TweenInfo.new(0.12), {TextColor3 = originalColor}):Play()
            end)

            callback()
        end)
        return btn
    end

    local columnsH = Instance.new("Frame", mainHolder)
    columnsH.Size = UDim2.new(1, 0, 0, 0)
    columnsH.AutomaticSize = Enum.AutomaticSize.Y
    columnsH.BackgroundTransparency = 1

    local leftColH = Instance.new("Frame", columnsH)
    leftColH.Size = UDim2.new(0.5, -13, 0, 0)
    leftColH.AutomaticSize = Enum.AutomaticSize.Y
    leftColH.BackgroundTransparency = 1
    Instance.new("UIListLayout", leftColH).Padding = UDim.new(0, 10)

    local rightColH = Instance.new("Frame", columnsH)
    rightColH.Size = UDim2.new(0.5, -15, 0, 0)
    rightColH.Position = UDim2.new(0.5, 1, 0, 0)
    rightColH.AutomaticSize = Enum.AutomaticSize.Y
    rightColH.BackgroundTransparency = 1
    Instance.new("UIListLayout", rightColH).Padding = UDim.new(0, 10)

    local boxMap, contentMap = CreateGroupbox(leftColH, "Map Objects")
    boxMap.BackgroundColor3 = Color3.fromRGB(20,20,20)
    boxMap.BackgroundTransparency = 1
    boxMap.BorderSizePixel = 0
    boxMap.AutomaticSize = Enum.AutomaticSize.Y
    Instance.new("UICorner", boxMap).CornerRadius = UDim.new(0,8)
    Instance.new("UIStroke", boxMap).Color = Color3.fromRGB(70,70,70)
    Instance.new("UIListLayout", contentMap).Padding = UDim.new(0, 8)
    Instance.new("UIPadding", contentMap).PaddingLeft = UDim.new(0, 10)

    CreateButton(contentMap, "TP Computer", function()
        local pcs = getPCs()
        if #pcs > 0 then
            teleportTo(pcs[1].Screen.CFrame * CFrame.new(-3.5, 0, 0))
        end
    end)

    CreateButton(contentMap, "TP Exitdoor", function()
        local doors = getDoors()
        if #doors > 0 then
            teleportTo(doors[1].Door.CFrame)
        end
    end)

    CreateButton(contentMap, "TP Freezepods", function()
        local pods = getFreezepods()
        if #pods > 0 then
            teleportTo(pods[1].CFrame)
        end
    end)

    CreateButton(contentMap, "TP Crystal Cove", function()
        local point = getMapPoints("Crystal") or getMapPoints("Cove")
        if point then teleportTo(point.CFrame) end
    end)

    CreateButton(contentMap, "TP Beast Cave", function()
        local point = getMapPoints("Cave") or getMapPoints("Beast")
        if point then teleportTo(point.CFrame) end
    end)

    CreateButton(contentMap, "TP Map", function()
        teleportTo(CFrame.new(0, 10, 0))
    end)

    local boxExtra, contentExtra = CreateGroupbox(rightColH, "Extras")
    boxExtra.BackgroundColor3 = Color3.fromRGB(20,20,20)
    boxExtra.BackgroundTransparency = 1
    boxExtra.BorderSizePixel = 0
    boxExtra.AutomaticSize = Enum.AutomaticSize.Y
    Instance.new("UICorner", boxExtra).CornerRadius = UDim.new(0,8)
    Instance.new("UIStroke", boxExtra).Color = Color3.fromRGB(70,70,70)
    Instance.new("UIListLayout", contentExtra).Padding = UDim.new(0, 8)
    Instance.new("UIPadding", contentExtra).PaddingLeft = UDim.new(0, 10)

    CreateButton(contentExtra, "Teleport to Beast", function()
        local beast = getBeast()
        if beast and beast.Character and beast.Character:FindFirstChild("HumanoidRootPart") then
            teleportTo(beast.Character.HumanoidRootPart.CFrame * CFrame.new(0, 0, 3))
        end
    end)

    CreateButton(contentExtra, "Reset Character", function()
        if Player.Character and Player.Character:FindFirstChild("Humanoid") then
            Player.Character.Humanoid.Health = 0
        end
    end)

    CreateButton(contentExtra, "Server Rejoin", function()
        TeleportService:Teleport(game.PlaceId, Player)
    end)

    CreateButton(contentExtra, "Random Servers", function()
        local servers = game:GetService("HttpService"):JSONDecode(game:HttpGet("https://games.roblox.com/v1/games/"..game.PlaceId.."/servers/Public?sortOrder=Asc&limit=100"))
        if servers.data and #servers.data > 0 then
            local randomServer = servers.data[math.random(1, #servers.data)]
            TeleportService:TeleportToPlaceInstance(game.PlaceId, randomServer.id, Player)
        end
    end)

    local boxPlayers, contentPlayers = CreateGroupbox(mainHolder, "Players Teleport")
    boxPlayers.Size = UDim2.new(1, -10, 0, 0)
    boxPlayers.BackgroundColor3 = Color3.fromRGB(0,0,0)
    boxPlayers.BackgroundTransparency = 1
    boxPlayers.BorderSizePixel = 0
    boxPlayers.AutomaticSize = Enum.AutomaticSize.Y
    Instance.new("UICorner", boxPlayers).CornerRadius = UDim.new(0,8)
    Instance.new("UIStroke", boxPlayers).Color = Color3.fromRGB(70,70,70)

    local refreshBtn = Instance.new("TextButton", boxPlayers)
    refreshBtn.Size = UDim2.new(0, 80, 0, 25)
    refreshBtn.Position = UDim2.new(1, -85, 0, 5)
    refreshBtn.BackgroundTransparency = 1
    refreshBtn.Text = "Refresh"
    refreshBtn.Font = Enum.Font.GothamBold
    refreshBtn.TextSize = 13
    refreshBtn.TextColor3 = Color3.fromRGB(220, 220, 220)
    refreshBtn.BorderSizePixel = 0

    local scrollPlayers = Instance.new("ScrollingFrame", contentPlayers)
    scrollPlayers.Size = UDim2.new(1, 0, 0, 220)
    scrollPlayers.BackgroundTransparency = 1
    scrollPlayers.ScrollBarThickness = 4
    scrollPlayers.CanvasSize = UDim2.new(0, 0, 0, 0)
    scrollPlayers.AutomaticCanvasSize = Enum.AutomaticSize.Y
    Instance.new("UIListLayout", scrollPlayers).Padding = UDim.new(0, 8)
    Instance.new("UIPadding", scrollPlayers).PaddingTop = UDim.new(0, 5)

    local function refreshPlayerList()
        for _,v in pairs(scrollPlayers:GetChildren()) do
            if v:IsA("Frame") then v:Destroy() end
        end

        for _,plr in pairs(Players:GetPlayers()) do
            if plr ~= Player then
                local plrFrame = Instance.new("Frame", scrollPlayers)
                plrFrame.Size = UDim2.new(1, -5, 0, 45)
                plrFrame.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
                plrFrame.BackgroundTransparency = 0.4
                plrFrame.BorderSizePixel = 0
                Instance.new("UICorner", plrFrame).CornerRadius = UDim.new(0, 6)

                local thumb = Instance.new("ImageLabel", plrFrame)
                thumb.Size = UDim2.new(0, 35, 0, 35)
                thumb.Position = UDim2.new(0, 8, 0.5, -17.5)
                thumb.BackgroundTransparency = 1
                thumb.Image = Players:GetUserThumbnailAsync(plr.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
                Instance.new("UICorner", thumb).CornerRadius = UDim.new(0, 6)

                local name = Instance.new("TextLabel", plrFrame)
                name.Size = UDim2.new(1, -130, 1, 0)
                name.Position = UDim2.new(0, 50, 0, 0)
                name.BackgroundTransparency = 1
                name.Text = plr.DisplayName.. "\n@".. plr.Name
                name.Font = Enum.Font.GothamBold
                name.TextSize = 13
                name.TextColor3 = Color3.fromRGB(255, 255, 255)
                name.TextXAlignment = Enum.TextXAlignment.Left
                name.TextYAlignment = Enum.TextYAlignment.Center

                local tpBtn = Instance.new("TextButton", plrFrame)
                tpBtn.Size = UDim2.new(0, 75, 0, 30)
                tpBtn.Position = UDim2.new(1, -80, 0.5, -15)
                tpBtn.BackgroundColor3 = Color3.fromRGB(230, 230, 230)
                tpBtn.Text = "Teleport"
                tpBtn.Font = Enum.Font.GothamBold
                tpBtn.TextSize = 13
                tpBtn.TextColor3 = Color3.fromRGB(0, 0, 0)
                tpBtn.BorderSizePixel = 0
                Instance.new("UICorner", tpBtn).CornerRadius = UDim.new(0, 6)

                tpBtn.MouseButton1Click:Connect(function()
                    if plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") then
                        teleportTo(plr.Character.HumanoidRootPart.CFrame * CFrame.new(0, 0, 2))
                    end
                end)
            end
        end
    end

    refreshBtn.MouseButton1Click:Connect(refreshPlayerList)
    refreshPlayerList()
    Players.PlayerAdded:Connect(refreshPlayerList)
    Players.PlayerRemoving:Connect(refreshPlayerList)
end

do
    local settingsPageH = pages["Setting"]
    local TweenService = game:GetService("TweenService")
    local HttpService = game:GetService("HttpService")
    local Lighting = game:GetService("Lighting")
    local Stats = game:GetService("Stats")
    local RunService = game:GetService("RunService")
    local Player = game:GetService("Players").LocalPlayer
    local playerGui = Player:WaitForChild("PlayerGui")

    pcall(function() setfpscap(0) end)

    for _,v in pairs(settingsPageH:GetChildren()) do
        if v:IsA("Frame") then v:Destroy() end
    end

    local function GetMainFrame()
        if frame then return frame end
        local ui = playerGui:FindFirstChild("EclipseUI")
        if not ui then
            ui = playerGui:WaitForChild("EclipseUI", 5)
        end
        if not ui then return nil end
        return ui:FindFirstChild("Main", true)
    end

    if not isfolder("FTF_Eclipse") then makefolder("FTF_Eclipse") end

local backgrounds = {
    {"Style 1",  "122415743953162"},
    {"Style 2",  "130108633476177"},
    {"Style 3",  "103432456204846"},
    {"Style 4",  "96152990832798"},
    {"Style 5",  "92787928900360"},
    {"Style 6",  "109143338870022"},
    {"Style 7",  "78186972924904"},
    {"Style 8",  "105066440016571"},
    {"Style 9",  "110215769551010"},
    {"Style 10", "115541469321190"},
    {"Style 11", "97984932480755"},
    {"Style 12", "86192845180549"},
    {"Style 13", "85784609294289"},
    {"Style 14", "140636010520663"},
    {"Style 15", "124240486073107"},
    {"Style 16", "85635291549219"},
    {"Style 17", "117512819334968"},
    {"Style 18", "111750153717391"},
    {"Style 19", "98791036867631"},
    {"Style 20", "131737959610359"},
    {"Style 21", "81997082602790"},
    {"Style 22", "117151748213203"},
    {"Style 23", "112483283923855"},
    {"Style 24", "109490272700736"},
    {"Style 25", "125661929366351"},
    {"Style 26", "74184537251110"},
    {"Style 27", "124786302962772"},
    {"Style 28", "125474858681812"},
    {"Style 29", "99142368271124"},
    {"Style 30", "94865353552525"},
    {"Style 31", "120484401704545"},
}

    getgenv().BackgroundLocked = getgenv().BackgroundLocked or false
    getgenv().ShowFPS = getgenv().ShowFPS or false
    getgenv().ShowPing = getgenv().ShowPing or false
    getgenv().ShowCPU = getgenv().ShowCPU or false
    if getgenv().TouchScreen == nil then getgenv().TouchScreen = true end

    local function SaveConfig()
        local data = {
            BackgroundID = getgenv().CustomBackgroundID or "",
            UIBackground = getgenv().UIBackground or "Style 1",
            Font = getgenv().UIFont or "Gotham",
            BackgroundLocked = getgenv().BackgroundLocked,
            ShowFPS = getgenv().ShowFPS, ShowPing = getgenv().ShowPing, ShowCPU = getgenv().ShowCPU,
            TouchScreen = getgenv().TouchScreen,
            ShineColor = getgenv().ShineColor and {R = getgenv().ShineColor.R, G = getgenv().ShineColor.G, B = getgenv().ShineColor.B} or nil,
        }
        pcall(function()
            writefile("FTF_Eclipse/config.json", HttpService:JSONEncode(data))
        end)
    end

    local function LoadConfig()
        if isfile("FTF_Eclipse/config.json") then
            local success, data = pcall(function()
                return HttpService:JSONDecode(readfile("FTF_Eclipse/config.json"))
            end)
            if success and data then
                getgenv().CustomBackgroundID = data.BackgroundID or ""
                getgenv().UIBackground = data.UIBackground or "Style 1"
                getgenv().UIFont = data.Font or "Gotham"
                getgenv().BackgroundLocked = data.BackgroundLocked or false
                getgenv().ShowFPS = data.ShowFPS or false
                getgenv().ShowPing = data.ShowPing or false
                getgenv().ShowCPU = data.ShowCPU or false
                if data.TouchScreen == nil then
                    getgenv().TouchScreen = true
                else
                    getgenv().TouchScreen = data.TouchScreen
                end
                if data.ShineColor then
                    getgenv().ShineColor = Color3.new(data.ShineColor.R, data.ShineColor.G, data.ShineColor.B)
                end
                return data
            end
        end
        getgenv().UIBackground = "Style 1"
        getgenv().UIFont = "Gotham"
        getgenv().CustomBackgroundID = backgrounds[1][2]
        getgenv().BackgroundLocked = false
        if getgenv().TouchScreen == nil then getgenv().TouchScreen = true end
        SaveConfig()
        return nil
    end

    local function UpdateBackground(id, force)
        if getgenv().BackgroundLocked and not force then return end
        local mainFrame = GetMainFrame()
        if not mainFrame then return end
        local oldBg = mainFrame:FindFirstChild("CustomBg")
        if oldBg then oldBg:Destroy() end
        if id and id ~= "" then
            local bg = Instance.new("ImageLabel", mainFrame)
            bg.Name = "CustomBg"
            bg.Size = UDim2.new(1,0,1,0)
            bg.Position = UDim2.new(0,0,0,0)
            bg.BackgroundTransparency = 1
            bg.Image = "rbxassetid://".. tostring(id)
            bg.ImageTransparency = 0.15
            bg.ScaleType = Enum.ScaleType.Crop
            bg.ZIndex = 0
        end
    end

    LoadConfig()

    task.spawn(function()
        task.wait(0.5)
        pcall(function()
            if CrosshairLayer then CrosshairLayer.Visible = getgenv().TouchScreen end
        end)
    end)

    task.spawn(function()
        for i = 1, 20 do
            local mainFrame = GetMainFrame()
            if mainFrame then break end
            task.wait(0.25)
        end
        local id = getgenv().CustomBackgroundID
        if not id or id == "" then
            for _, b in ipairs(backgrounds) do
                if b[1] == getgenv().UIBackground then
                    id = b[2]
                    break
                end
            end
            if not id or id == "" then id = backgrounds[1][2] end
            getgenv().CustomBackgroundID = id
        end
        UpdateBackground(id, true)
    end)

    local container = Instance.new("Frame", settingsPageH)
    container.Size = UDim2.new(1, -20, 1, 0)
    container.Position = UDim2.new(0, 10, 0, 0)
    container.AutomaticSize = Enum.AutomaticSize.Y
    container.BackgroundTransparency = 1
    Instance.new("UIPadding", container).PaddingTop = UDim.new(0, 10)
    local layout = Instance.new("UIListLayout", container)
    layout.Padding = UDim.new(0, 8)
    layout.SortOrder = Enum.SortOrder.LayoutOrder

    local CurrentFont = Enum.Font[getgenv().UIFont] or Enum.Font.Gotham
    local function ApplyFont(font)
        CurrentFont = font
        local mainFrame = GetMainFrame()
        if mainFrame then
            for _, obj in ipairs(mainFrame:GetDescendants()) do
                if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
                    obj.Font = font
                end
            end
        end
        if fpsLabel then fpsLabel.Font = font end
    end
    ApplyFont(CurrentFont)

    local function CreateGroupbox(parent, title)
        local box = Instance.new("Frame", parent)
        box.Size = UDim2.new(1,0,0,0)
        box.BackgroundTransparency = 1
        box.BorderSizePixel = 0
        box.AutomaticSize = Enum.AutomaticSize.Y
        Instance.new("UICorner", box).CornerRadius = UDim.new(0,8)
        Instance.new("UIStroke", box).Color = Color3.fromRGB(70,70,70)

        local titleLabel = Instance.new("TextLabel", box)
        titleLabel.Size = UDim2.new(1,-20,0,20)
        titleLabel.Position = UDim2.new(0,10,0,0)
        titleLabel.BackgroundTransparency = 1
        titleLabel.Text = title
        titleLabel.Font = CurrentFont
        titleLabel.TextSize = 14
        titleLabel.TextColor3 = Color3.fromRGB(235,235,235)
        titleLabel.TextXAlignment = Enum.TextXAlignment.Left

        local content = Instance.new("Frame", box)
        content.Size = UDim2.new(1,0,0,0)
        content.Position = UDim2.new(0,0,0,22)
        content.BackgroundTransparency = 1
        content.AutomaticSize = Enum.AutomaticSize.Y

        local cl = Instance.new("UIListLayout", content)
        cl.Padding = UDim.new(0, 6)
        cl.SortOrder = Enum.SortOrder.LayoutOrder

        return box, content
    end

    local boxSettings, contentSettings = CreateGroupbox(container, "Appearance")

    local function CreateDropdown(parent, labelText, list, default, callback)
        local holder = Instance.new("Frame", parent)
        holder.Size = UDim2.new(1,0,0,35)
        holder.BackgroundColor3 = Color3.fromRGB(0,0,0)
        holder.BackgroundTransparency = 0.3
        holder.ClipsDescendants = false
        holder.AutomaticSize = Enum.AutomaticSize.Y
        Instance.new("UICorner", holder).CornerRadius = UDim.new(0,6)
        Instance.new("UIListLayout", holder).Padding = UDim.new(0,0)

        local top = Instance.new("Frame", holder)
        top.Size = UDim2.new(1,0,0,35)
        top.BackgroundTransparency = 1

        local label = Instance.new("TextLabel", top)
        label.Size = UDim2.new(1,-40,1,0)
        label.Position = UDim2.new(0,15,0,0)
        label.BackgroundTransparency = 1
        label.Text = labelText..": "..default
        label.Font = CurrentFont
        label.TextSize = 14
        label.TextColor3 = Color3.fromRGB(235,235,235)
        label.TextXAlignment = Enum.TextXAlignment.Left

        local arrow = Instance.new("TextLabel", top)
        arrow.Size = UDim2.new(0,20,1,0)
        arrow.Position = UDim2.new(1,-25,0,0)
        arrow.BackgroundTransparency = 1
        arrow.Text = "v"
        arrow.Font = CurrentFont
        arrow.TextSize = 12
        arrow.TextColor3 = Color3.fromRGB(180,180,180)

        local clickArea = Instance.new("TextButton", top)
        clickArea.Size = UDim2.new(1,0,1,0)
        clickArea.BackgroundTransparency = 1
        clickArea.Text = ""

        local dropdownFrame = Instance.new("Frame", holder)
        dropdownFrame.Size = UDim2.new(1,-8,0,0)
        dropdownFrame.Position = UDim2.new(0,4,0,0)
        dropdownFrame.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
        dropdownFrame.BackgroundTransparency = 0.05
        dropdownFrame.ClipsDescendants = true
        Instance.new("UICorner", dropdownFrame).CornerRadius = UDim.new(0,6)
        Instance.new("UIStroke", dropdownFrame).Color = Color3.fromRGB(45,45,50)
        Instance.new("UIListLayout", dropdownFrame).Padding = UDim.new(0,0)

        local isOpen = false
        local dropdownHeight = #list * 34

        for i, data in ipairs(list) do
            local valueName = type(data) == "table" and data[1] or data
            local option = Instance.new("TextButton", dropdownFrame)
            option.Size = UDim2.new(1,0,0,34)
            option.BackgroundTransparency = 1
            option.Text = valueName
            option.Font = CurrentFont
            option.TextSize = 14
            option.TextColor3 = option.Text == default and Color3.fromRGB(255,255,255) or Color3.fromRGB(170,170,170)
            option.BorderSizePixel = 0
            option.AutoButtonColor = false

            if i < #list then
                local line = Instance.new("Frame", option)
                line.Size = UDim2.new(1,-20,0,1)
                line.Position = UDim2.new(0,10,1,0)
                line.BackgroundColor3 = Color3.fromRGB(35,35,40)
                line.BorderSizePixel = 0
                line.ZIndex = 2
            end

            option.MouseButton1Click:Connect(function()
                local value = type(data) == "table" and data[1] or data
                local id = type(data) == "table" and data[2] or ""
                label.Text = labelText..": "..value
                for _, opt in pairs(dropdownFrame:GetChildren()) do
                    if opt:IsA("TextButton") then opt.TextColor3 = Color3.fromRGB(170,170,170) end
                end
                option.TextColor3 = Color3.fromRGB(255,255,255)

                getgenv().UIBackground = value
                getgenv().CustomBackgroundID = id
                getgenv().BackgroundLocked = true
                UpdateBackground(id, true)
                SaveConfig()

                TweenService:Create(dropdownFrame, TweenInfo.new(0.25, Enum.EasingStyle.Quad), {Size = UDim2.new(1,-8,0,0)}):Play()
                arrow.Text = "v"
                task.wait(0.25)
                isOpen = false
            end)
        end

        clickArea.MouseButton1Click:Connect(function()
            isOpen = not isOpen
            if isOpen then
                arrow.Text = "^"
                TweenService:Create(dropdownFrame, TweenInfo.new(0.3, Enum.EasingStyle.Quad), {Size = UDim2.new(1,-8,0,dropdownHeight)}):Play()
            else
                arrow.Text = "v"
                TweenService:Create(dropdownFrame, TweenInfo.new(0.25, Enum.EasingStyle.Quad), {Size = UDim2.new(1,-8,0,0)}):Play()
            end
        end)
    end

    CreateDropdown(contentSettings, "UI Background", backgrounds, getgenv().UIBackground, function(data) end)

    do
        local holder = Instance.new("Frame", contentSettings)
        holder.Size = UDim2.new(1,0,0,35)
        holder.BackgroundColor3 = Color3.fromRGB(0,0,0)
        holder.BackgroundTransparency = 0.3
        Instance.new("UICorner", holder).CornerRadius = UDim.new(0,6)
        local label = Instance.new("TextLabel", holder)
        label.Size = UDim2.new(1,0,1,0)
        label.Position = UDim2.new(0,15,0,0)
        label.BackgroundTransparency = 1
        label.Text = "Custom Background ID"
        label.Font = CurrentFont
        label.TextSize = 14
        label.TextColor3 = Color3.fromRGB(255,255,255)
        label.TextXAlignment = Enum.TextXAlignment.Left
        local inputBox = Instance.new("TextBox", holder)
        inputBox.Size = UDim2.new(0,80,0,24)
        inputBox.Position = UDim2.new(1,-90,0.5,-12)
        inputBox.BackgroundColor3 = Color3.fromRGB(0,0,0)
        inputBox.BackgroundTransparency = 0.2
        inputBox.PlaceholderText = "ID..."
        inputBox.Font = CurrentFont
        inputBox.TextSize = 13
        inputBox.TextColor3 = Color3.fromRGB(235,235,235)
        inputBox.PlaceholderColor3 = Color3.fromRGB(100,100,100)
        inputBox.TextXAlignment = Enum.TextXAlignment.Center
        inputBox.BorderSizePixel = 0
        Instance.new("UICorner", inputBox).CornerRadius = UDim.new(0,5)
        inputBox.FocusLost:Connect(function(enter)
            if enter then
                local id = inputBox.Text:match("%d+")
                if id then
                    getgenv().CustomBackgroundID = id
                    getgenv().UIBackground = "Custom"
                    getgenv().BackgroundLocked = true
                    UpdateBackground(id, true)
                    SaveConfig()
                end
            end
        end)
    end

    local fonts = {}
    for _, font in pairs(Enum.Font:GetEnumItems()) do table.insert(fonts, font.Name) end
    table.sort(fonts)
    CreateDropdown(contentSettings, "UI Font", fonts, getgenv().UIFont, function(fontName)
        getgenv().UIFont = fontName
        ApplyFont(Enum.Font[fontName])
        SaveConfig()
    end)

do
    local holder = Instance.new("Frame", contentSettings)
    holder.Size = UDim2.new(1, 0, 0, 68)
    holder.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    holder.BackgroundTransparency = 0.3
    Instance.new("UICorner", holder).CornerRadius = UDim.new(0, 6)

    local label = Instance.new("TextLabel", holder)
    label.Size = UDim2.new(1, 0, 0, 20)
    label.Position = UDim2.new(0, 15, 0, 6)
    label.BackgroundTransparency = 1
    label.Text = "Shine Color"
    label.Font = CurrentFont
    label.TextSize = 14
    label.TextColor3 = Color3.fromRGB(255, 255, 255)
    label.TextXAlignment = Enum.TextXAlignment.Left

    local preview = Instance.new("Frame", holder)
    preview.Size = UDim2.new(0, 24, 0, 24)
    preview.Position = UDim2.new(1, -34, 0, 6)
    preview.BackgroundColor3 = getgenv().ShineColor or Color3.fromRGB(255, 255, 255)
    preview.BorderSizePixel = 0
    Instance.new("UICorner", preview).CornerRadius = UDim.new(1, 0)
    Instance.new("UIStroke", preview).Color = Color3.fromRGB(60, 60, 60)

    local colors = {
        Color3.fromRGB(255, 255, 255),
        Color3.fromRGB(255, 0, 0),
        Color3.fromRGB(0, 170, 255),
        Color3.fromRGB(0, 255, 120),
        Color3.fromRGB(255, 200, 0),
        Color3.fromRGB(170, 0, 255),
        Color3.fromRGB(255, 80, 200),
        Color3.fromRGB(255, 120, 0),
    }

    local function ApplyShineColor(color)
        getgenv().ShineColor = color
        preview.BackgroundColor3 = color
        pcall(SaveConfig)
        for _, data in pairs(tabShines) do
            if data.gradient and data.gradient.Parent then
                data.gradient.Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
                    ColorSequenceKeypoint.new(0.5, color),
                    ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 255, 255)),
                })
                data.gradient.Transparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 1),
                    NumberSequenceKeypoint.new(0.5, 0),
                    NumberSequenceKeypoint.new(1, 1),
                })
            end
        end
    end

    if getgenv().ShineColor then
        task.delay(0.5, function() ApplyShineColor(getgenv().ShineColor) end)
    end

    local x = 15
    for _, col in ipairs(colors) do
        local btn = Instance.new("TextButton", holder)
        btn.Size = UDim2.new(0, 22, 0, 22)
        btn.Position = UDim2.new(0, x, 0, 34)
        btn.BackgroundColor3 = col
        btn.Text = ""
        btn.AutoButtonColor = false
        btn.BorderSizePixel = 0
        Instance.new("UICorner", btn).CornerRadius = UDim.new(1, 0)
        Instance.new("UIStroke", btn).Color = Color3.fromRGB(50, 50, 50)
        btn.Activated:Connect(function()
            ApplyShineColor(col)
            Notify("Theme System", "Shine color applied!", 3)
            TweenService:Create(btn, TweenInfo.new(0.1), {Size = UDim2.new(0, 18, 0, 18)}):Play()
            task.delay(0.1, function()
                TweenService:Create(btn, TweenInfo.new(0.15), {Size = UDim2.new(0, 22, 0, 22)}):Play()
            end)
        end)
        x += 28
    end

    local hexBox = Instance.new("TextBox", holder)
    hexBox.Size = UDim2.new(0, 70, 0, 22)
    hexBox.Position = UDim2.new(1, -80, 0, 34)
    hexBox.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
    hexBox.PlaceholderText = "HEX"
    hexBox.Text = ""
    hexBox.Font = CurrentFont
    hexBox.TextSize = 12
    hexBox.TextColor3 = Color3.fromRGB(255, 255, 255)
    hexBox.PlaceholderColor3 = Color3.fromRGB(100, 100, 100)
    hexBox.TextXAlignment = Enum.TextXAlignment.Center
    hexBox.BorderSizePixel = 0
    Instance.new("UICorner", hexBox).CornerRadius = UDim.new(0, 6)
    hexBox.FocusLost:Connect(function(enter)
        if not enter then return end
        local hex = hexBox.Text:gsub("#", ""):gsub("%s+", "")
        if #hex == 6 then
            local ok, col = pcall(function() return Color3.fromHex(hex) end)
            if ok and col then
                ApplyShineColor(col)
                Notify("FTF Eclipse V3.5", "Shine color applied!", 3)
            end
        end
    end)
end

    local boxStats, contentStats = CreateGroupbox(container, "Configuration")

    local function CreateToggle(parent, text, default, callback)
        local toggleFrame = Instance.new("Frame", parent)
        toggleFrame.Size = UDim2.new(1, 0, 0, 22)
        toggleFrame.BackgroundTransparency = 1

        local label = Instance.new("TextLabel", toggleFrame)
        label.Size = UDim2.new(1, -50, 1, 0)
        label.Position = UDim2.new(0, 18, 0, 0)
        label.BackgroundTransparency = 1
        label.Text = text
        label.Font = CurrentFont
        label.TextSize = 13
        label.TextColor3 = Color3.fromRGB(180, 180, 180)
        label.TextXAlignment = Enum.TextXAlignment.Left

        local toggle = Instance.new("TextButton", toggleFrame)
        toggle.Size = UDim2.new(0, 38, 0, 17)
        toggle.Position = UDim2.new(1, -40, 0.5, -9)
        toggle.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        toggle.BackgroundTransparency = default and 0 or 1
        toggle.Text = ""
        toggle.AutoButtonColor = false
        Instance.new("UICorner", toggle).CornerRadius = UDim.new(1, 0)

        local stroke = Instance.new("UIStroke", toggle)
        stroke.Color = default and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(100, 100, 100)
        stroke.Thickness = 1.5

        local circle = Instance.new("Frame", toggle)
        circle.Size = UDim2.new(0, 14, 0, 14)
        circle.Position = default and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7)
        circle.BackgroundColor3 = default and Color3.fromRGB(30, 30, 30) or Color3.fromRGB(220, 220, 220)
        circle.BorderSizePixel = 0
        Instance.new("UICorner", circle).CornerRadius = UDim.new(1, 0)

        local enabled = default
        toggle.MouseButton1Click:Connect(function()
            enabled = not enabled
            TweenService:Create(circle, TweenInfo.new(0.15, Enum.EasingStyle.Quad), {
                Position = enabled and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7),
                BackgroundColor3 = enabled and Color3.fromRGB(30, 30, 30) or Color3.fromRGB(220, 220, 220)
            }):Play()
            TweenService:Create(toggle, TweenInfo.new(0.15, Enum.EasingStyle.Quad), {
                BackgroundTransparency = enabled and 0 or 1,
                BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            }):Play()
            TweenService:Create(stroke, TweenInfo.new(0.15), {
                Color = enabled and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(100, 100, 100)
            }):Play()
            if callback then callback(enabled) end
            SaveConfig()
        end)
        return toggleFrame
    end

    CreateToggle(contentStats, "Touch Screen Interface", getgenv().TouchScreen, function(enabled)
        getgenv().TouchScreen = enabled
        pcall(function()
            if CrosshairLayer then CrosshairLayer.Visible = enabled end
        end)
    end)

    local fpsGui, fpsLabel
    local fpsConnection

    local function CreateFPSCounter()
        if fpsGui then fpsGui:Destroy() end
        fpsGui = Instance.new("ScreenGui")
        fpsGui.Name = "FPSCounter"
        fpsGui.ResetOnSpawn = false
        fpsGui.Parent = playerGui

        local frame = Instance.new("Frame", fpsGui)
        frame.Size = UDim2.new(0, 180, 0, 25)
        frame.Position = UDim2.new(0, 10, 0, 1)
        frame.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
        frame.BackgroundTransparency = 0.3
        frame.BorderSizePixel = 0
        Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 6)

        fpsLabel = Instance.new("TextLabel", frame)
        fpsLabel.Size = UDim2.new(1, 0, 1, 0)
        fpsLabel.BackgroundTransparency = 1
        fpsLabel.Text = "FPS: 0 (Optimized)"
        fpsLabel.TextColor3 = Color3.fromRGB(0, 255, 0)
        fpsLabel.Font = CurrentFont
        fpsLabel.TextSize = 14
        fpsLabel.TextXAlignment = Enum.TextXAlignment.Center

        local lastTick = tick()
        local frameCount = 0

        fpsConnection = RunService.RenderStepped:Connect(function()
            frameCount = frameCount + 1
            if tick() - lastTick >= 0.25 then
                local currentFps = math.floor(frameCount / (tick() - lastTick) + 0.5)
                frameCount = 0
                lastTick = tick()

                local status = "(Optimized)"
                local color = Color3.fromRGB(0, 255, 0)

                if currentFps < 30 then
                    status = "(Laggy)"
                    color = Color3.fromRGB(255, 0, 0)
                elseif currentFps < 60 then
                    status = "(Normal)"
                    color = Color3.fromRGB(255, 255, 0)
                elseif currentFps >= 120 then
                    status = "(Ultra)"
                    color = Color3.fromRGB(0, 255, 255)
                end

                fpsLabel.Text = "FPS: ".. currentFps.." ".. status
                fpsLabel.TextColor3 = color
            end
        end)
    end

    CreateToggle(contentStats, "Show FPS", getgenv().ShowFPS, function(state)
        getgenv().ShowFPS = state
        if state then
            CreateFPSCounter()
        else
            if fpsConnection then fpsConnection:Disconnect() end
            if fpsGui then fpsGui:Destroy() end
        end
    end)

    local pingLabel, cpuLabel
    CreateToggle(contentStats, "Show Ping", getgenv().ShowPing, function(state)
        getgenv().ShowPing = state
        if state and not pingLabel then
            local screenGui = Instance.new("ScreenGui", playerGui)
            screenGui.Name = "PINGCounter"
            local frame = Instance.new("Frame", screenGui)
            frame.Size = UDim2.new(0, 120, 0, 25) frame.Position = UDim2.new(0, 10, 0, 30)
            frame.BackgroundColor3 = Color3.fromRGB(0, 0, 0) frame.BackgroundTransparency = 0.3
            Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 6)
            pingLabel = Instance.new("TextLabel", frame)
            pingLabel.Size = UDim2.new(1, 0, 1, 0) pingLabel.BackgroundTransparency = 1
            pingLabel.Font = CurrentFont pingLabel.TextSize = 14 pingLabel.TextXAlignment = Enum.TextXAlignment.Center
            task.spawn(function()
                while getgenv().ShowPing do
                    local ping = 0
                    pcall(function() ping = math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue()) end)
                    pingLabel.Text = "PING: ".. ping.."ms"
                    pingLabel.TextColor3 = ping > 150 and Color3.fromRGB(255,0,0) or ping > 80 and Color3.fromRGB(255,165,0) or Color3.fromRGB(0,255,0)
                    task.wait(0.5)
                end
            end)
        elseif not state and pingLabel then pingLabel.Parent:Destroy() pingLabel = nil end
    end)

    CreateToggle(contentStats, "Show CPU", getgenv().ShowCPU, function(state)
        getgenv().ShowCPU = state
        if state and not cpuLabel then
            local screenGui = Instance.new("ScreenGui", playerGui)
            screenGui.Name = "CPUCounter"
            local frame = Instance.new("Frame", screenGui)
            frame.Size = UDim2.new(0, 120, 0, 25) frame.Position = UDim2.new(0, 10, 0, 60)
            frame.BackgroundColor3 = Color3.fromRGB(0, 0, 0) frame.BackgroundTransparency = 0.3
            Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 6)
            cpuLabel = Instance.new("TextLabel", frame)
            cpuLabel.Size = UDim2.new(1, 0, 1, 0) cpuLabel.BackgroundTransparency = 1
            cpuLabel.Font = CurrentFont cpuLabel.TextSize = 14 cpuLabel.TextXAlignment = Enum.TextXAlignment.Center
            task.spawn(function()
                while getgenv().ShowCPU do
                    local physics = Stats.PerformanceStats:GetValue("PhysicsStepMs")
                    local render = Stats.PerformanceStats:GetValue("RenderMs")
                    local total = physics + render
                    cpuLabel.Text = string.format("CPU: %.1fms", total)
                    cpuLabel.TextColor3 = total > 16 and Color3.fromRGB(255,0,0) or total > 8 and Color3.fromRGB(255,255,0) or Color3.fromRGB(0,200,255)
                    task.wait(0.25)
                end
            end)
        elseif not state and cpuLabel then cpuLabel.Parent:Destroy() cpuLabel = nil end
    end)

local boxSave, contentSave = CreateGroupbox(container, "Save System")

local HttpService = game:GetService("HttpService")

pcall(function()
    if isfolder and not isfolder("FTF_Eclipse/configs") then makefolder("FTF_Eclipse/configs") end
end)

local saveLayout = contentSave:FindFirstChildOfClass("UIListLayout")
if not saveLayout then saveLayout = Instance.new("UIListLayout", contentSave) end
saveLayout.FillDirection = Enum.FillDirection.Vertical
saveLayout.SortOrder = Enum.SortOrder.LayoutOrder
saveLayout.Padding = UDim.new(0, 6)

local SelectedConfig = nil
local ConfigList = {}

local function SanitizeName(name)
    if not name then return "" end
    name = tostring(name):gsub("^%s+", ""):gsub("%s+$", "")
    name = name:gsub("[^%w%-%_ ]", "")
    name = name:gsub("%s+", " ")
    name = name:gsub("^%s+", ""):gsub("%s+$", "")
    return name
end

local function SafeEncode(v, seen)
    local t = typeof(v)
    if t == "boolean" or t == "string" then
        return v
    elseif t == "number" then
        if v ~= v or v == math.huge or v == -math.huge then return 0 end
        return v
    elseif t == "Color3" then
        return { __type = "Color3", R = v.R, G = v.G, B = v.B }
    elseif t == "table" then
        seen = seen or {}
        if seen[v] then return nil end
        seen[v] = true
        local out = {}
        for k2, v2 in pairs(v) do
            if type(k2) == "string" or type(k2) == "number" then
                local enc = SafeEncode(v2, seen)
                if enc ~= nil then out[k2] = enc end
            end
        end
        seen[v] = nil
        return out
    else
        return nil
    end
end

local function SafeJSONEncode(data)
    local ok, json = pcall(function() return HttpService:JSONEncode(data) end)
    if not ok or not json then return nil end
    local ok2 = pcall(function() HttpService:JSONDecode(json) end)
    if not ok2 then return nil end
    return json
end

local function GatherAll()
    local data = {}
    for k, v in pairs(getgenv()) do
        local t = typeof(v)
        if t == "boolean" or t == "number" or t == "string" or t == "Color3" then
            if k ~= "BackgroundLocked" then
                local enc = SafeEncode(v)
                if enc ~= nil then data[k] = enc end
            end
        end
    end
    if getgenv().FTF_Sounds then data.FTF_Sounds = SafeEncode(getgenv().FTF_Sounds) end
    if getgenv().FTF_Shaders then data.FTF_Shaders = SafeEncode(getgenv().FTF_Shaders) end
    if getgenv().FTF_Calibration then data.FTF_Calibration = SafeEncode(getgenv().FTF_Calibration) end
    if getgenv().FTF_Textures then data.FTF_Textures = SafeEncode(getgenv().FTF_Textures) end
    if getgenv().FTF_JumpSkinID then data.FTF_JumpSkinID = getgenv().FTF_JumpSkinID end
    if getgenv().Eclipse_JumpSave then
        data.Eclipse_JumpData = SafeEncode(getgenv().Eclipse_JumpSave)
    elseif getgenv().Eclipse_JumpData then
        data.Eclipse_JumpData = SafeEncode(getgenv().Eclipse_JumpData)
    end
    data.TouchScreen = getgenv().TouchScreen
    data.ShowFPS = getgenv().ShowFPS
    data.ShowPing = getgenv().ShowPing
    data.ShowCPU = getgenv().ShowCPU
    data.UIBackground = getgenv().UIBackground
    data.CustomBackgroundID = getgenv().CustomBackgroundID
    data.UIFont = getgenv().UIFont
    return data
end

local function DecodeValue(v)
    if type(v) == "table" and v.__type == "Color3" then
        return Color3.new(v.R, v.G, v.B)
    elseif type(v) == "table" then
        local t = {}
        for k2, v2 in pairs(v) do
            t[k2] = DecodeValue(v2)
        end
        return t
    end
    return v
end

local function WriteConfig(name, data)
    local json = SafeJSONEncode(data)
    if not json then return false, "encode" end
    local path = "FTF_Eclipse/configs/"..name..".json"
    local ok = pcall(function() writefile(path, json) end)
    if not ok then return false, "writefile" end
    local ok2 = pcall(function()
        if not isfile or not isfile(path) then error("no file") end
        local back = HttpService:JSONDecode(readfile(path))
        if type(back) ~= "table" then error("bad json") end
    end)
    if not ok2 then return false, "verify" end
    return true
end

local function ApplyAllLoaded(data)
    if not data then return end
    for k, v in pairs(data) do
        if k ~= "Eclipse_JumpData" then
            getgenv()[k] = DecodeValue(v)
        end
    end
    if data.Eclipse_JumpData and typeof(data.Eclipse_JumpData) == "table" then
        getgenv().Eclipse_JumpData = data.Eclipse_JumpData
        getgenv().Eclipse_JumpSave = data.Eclipse_JumpData
        pcall(function()
            if writefile then writefile("Eclipse_JumpButtons_Save.json", HttpService:JSONEncode(data.Eclipse_JumpData)) end
        end)
        if getgenv().Eclipse_ApplyJumpButtons then
            task.spawn(function()
                task.wait(0.5)
                pcall(getgenv().Eclipse_ApplyJumpButtons)
            end)
        end
    end
    if getgenv().Eclipse_ToggleRegistry then
        for key, setState in pairs(getgenv().Eclipse_ToggleRegistry) do
            task.spawn(function()
                task.wait(0.3)
                if getgenv()[key] ~= nil then
                    pcall(setState, getgenv()[key], true)
                end
            end)
        end
    end
    if getgenv().Eclipse_ApplyFog then task.spawn(function() task.wait(0.4) pcall(getgenv().Eclipse_ApplyFog) end) end
    if getgenv().Eclipse_ApplySounds then task.spawn(function() task.wait(0.4) pcall(getgenv().Eclipse_ApplySounds) end) end
    if getgenv().Eclipse_ApplyShaders then task.spawn(function() task.wait(0.4) pcall(getgenv().Eclipse_ApplyShaders) end) end
    if getgenv().Eclipse_ApplyCalibration then task.spawn(function() task.wait(0.4) pcall(getgenv().Eclipse_ApplyCalibration) end) end
    if getgenv().Eclipse_ApplyTextures then task.spawn(function() task.wait(0.5) pcall(getgenv().Eclipse_ApplyTextures) end) end
    pcall(function() if CrosshairLayer then CrosshairLayer.Visible = getgenv().TouchScreen end end)
    pcall(function() if getgenv().CustomBackgroundID then UpdateBackground(getgenv().CustomBackgroundID, true) end end)
    pcall(function() if getgenv().UIFont then ApplyFont(Enum.Font[getgenv().UIFont] or Enum.Font.Gotham) end end)
    if getgenv().OnConfigLoaded then pcall(getgenv().OnConfigLoaded, data) end
    if SaveConfig then pcall(SaveConfig) end
end

local function GetConfigFiles()
    local list = {}
    pcall(function()
        if not listfiles then return end
        for _, path in ipairs(listfiles("FTF_Eclipse/configs")) do
            local name = tostring(path):match("([^/\\]+)%.json$")
            if name then table.insert(list, name) end
        end
    end)
    table.sort(list)
    return list
end

local dropHolder = Instance.new("Frame", contentSave)
dropHolder.LayoutOrder = 1
dropHolder.Size = UDim2.new(1, -12, 0, 35)
dropHolder.BackgroundColor3 = Color3.fromRGB(5, 5, 5)
dropHolder.ClipsDescendants = false
dropHolder.ZIndex = 10
Instance.new("UICorner", dropHolder).CornerRadius = UDim.new(0, 6)

local dropTop = Instance.new("Frame", dropHolder)
dropTop.Size = UDim2.new(1, 0, 1, 0)
dropTop.BackgroundTransparency = 1
dropTop.ZIndex = 10

local dropLabel = Instance.new("TextLabel", dropTop)
dropLabel.Size = UDim2.new(1, -40, 1, 0)
dropLabel.Position = UDim2.new(0, 15, 0, 0)
dropLabel.BackgroundTransparency = 1
dropLabel.Text = "Config: ---"
dropLabel.Font = CurrentFont
dropLabel.TextSize = 14
dropLabel.TextColor3 = Color3.fromRGB(235, 235, 235)
dropLabel.TextXAlignment = Enum.TextXAlignment.Left
dropLabel.ZIndex = 11

local dropArrow = Instance.new("TextLabel", dropTop)
dropArrow.Size = UDim2.new(0, 20, 1, 0)
dropArrow.Position = UDim2.new(1, -25, 0, 0)
dropArrow.BackgroundTransparency = 1
dropArrow.Text = "v"
dropArrow.Font = CurrentFont
dropArrow.TextSize = 12
dropArrow.TextColor3 = Color3.fromRGB(180, 180, 180)
dropArrow.ZIndex = 11

local dropdownFrame = Instance.new("Frame", contentSave)
dropdownFrame.LayoutOrder = 2
dropdownFrame.Size = UDim2.new(1, -12, 0, 0)
dropdownFrame.BackgroundColor3 = Color3.fromRGB(5, 5, 5)
dropdownFrame.ClipsDescendants = true
dropdownFrame.ZIndex = 9
Instance.new("UICorner", dropdownFrame).CornerRadius = UDim.new(0, 6)
Instance.new("UIListLayout", dropdownFrame).Padding = UDim.new(0, 0)

local isOpen = false
local function RefreshDropdown()
    for _, c in ipairs(dropdownFrame:GetChildren()) do
        if c:IsA("TextButton") or c:IsA("TextLabel") then c:Destroy() end
    end
    ConfigList = GetConfigFiles()
    local h = 0
    if #ConfigList == 0 then
        local empty = Instance.new("TextLabel", dropdownFrame)
        empty.Size = UDim2.new(1, 0, 0, 34)
        empty.BackgroundTransparency = 1
        empty.Text = "Nenhuma config salva"
        empty.Font = CurrentFont
        empty.TextSize = 13
        empty.TextColor3 = Color3.fromRGB(120, 120, 120)
        empty.ZIndex = 10
        h = 34
    else
        for _, name in ipairs(ConfigList) do
            local opt = Instance.new("TextButton", dropdownFrame)
            opt.Size = UDim2.new(1, 0, 0, 34)
            opt.BackgroundTransparency = 1
            opt.Text = name
            opt.Font = CurrentFont
            opt.TextSize = 14
            opt.TextColor3 = (name == SelectedConfig) and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(170, 170, 170)
            opt.AutoButtonColor = false
            opt.ZIndex = 10
            opt.MouseButton1Click:Connect(function()
                SelectedConfig = name
                dropLabel.Text = "Config: "..name
                isOpen = false
                dropArrow.Text = "v"
                TweenService:Create(dropdownFrame, TweenInfo.new(0.25), {Size = UDim2.new(1, -12, 0, 0)}):Play()
            end)
            h += 34
        end
    end
    if isOpen then
        TweenService:Create(dropdownFrame, TweenInfo.new(0.3), {Size = UDim2.new(1, -12, 0, h)}):Play()
    end
end

local dropClick = Instance.new("TextButton", dropTop)
dropClick.Size = UDim2.new(1, 0, 1, 0)
dropClick.BackgroundTransparency = 1
dropClick.Text = ""
dropClick.ZIndex = 12
dropClick.MouseButton1Click:Connect(function()
    isOpen = not isOpen
    RefreshDropdown()
    if isOpen then
        dropArrow.Text = "^"
        local h = #ConfigList == 0 and 34 or (#ConfigList * 34)
        TweenService:Create(dropdownFrame, TweenInfo.new(0.3), {Size = UDim2.new(1, -12, 0, h)}):Play()
    else
        dropArrow.Text = "v"
        TweenService:Create(dropdownFrame, TweenInfo.new(0.25), {Size = UDim2.new(1, -12, 0, 0)}):Play()
    end
end)
RefreshDropdown()

local nameHolder = Instance.new("Frame", contentSave)
nameHolder.LayoutOrder = 3
nameHolder.Size = UDim2.new(1, -12, 0, 35)
nameHolder.BackgroundColor3 = Color3.fromRGB(5, 5, 5)
Instance.new("UICorner", nameHolder).CornerRadius = UDim.new(0, 6)

local nameBox = Instance.new("TextBox", nameHolder)
nameBox.Size = UDim2.new(1, -20, 1, 0)
nameBox.Position = UDim2.new(0, 10, 0, 0)
nameBox.BackgroundTransparency = 1
nameBox.PlaceholderText = "Config name"
nameBox.Text = ""
nameBox.Font = CurrentFont
nameBox.TextSize = 14
nameBox.TextColor3 = Color3.fromRGB(235, 235, 235)
nameBox.PlaceholderColor3 = Color3.fromRGB(120, 120, 120)
nameBox.TextXAlignment = Enum.TextXAlignment.Center
nameBox.ClearTextOnFocus = false

local function ShowConfirm(title, desc, confirmText, onConfirm, showInput, defaultInput)
    local gui = playerGui:FindFirstChild("EclipseUI")
    if not gui then return end
    local old = gui:FindFirstChild("EclipseConfirm")
    if old then old:Destroy() end
    local popup = Instance.new("Frame")
    popup.Name = "EclipseConfirm"
    popup.Size = UDim2.new(0, 420, 0, showInput and 245 or 195)
    popup.Position = UDim2.new(0.5, -210, 0.5, showInput and -122 or -97)
    popup.BackgroundColor3 = Color3.fromRGB(5, 5, 5)
    popup.BorderSizePixel = 0
    popup.ZIndex = 100
    popup.Parent = gui
    Instance.new("UICorner", popup).CornerRadius = UDim.new(0, 10)
    local t = Instance.new("TextLabel", popup)
    t.Size = UDim2.new(1, -30, 0, 30) t.Position = UDim2.new(0, 15, 0, 12)
    t.BackgroundTransparency = 1 t.Text = title t.Font = CurrentFont t.TextSize = 18
    t.TextColor3 = Color3.fromRGB(255, 255, 255) t.TextXAlignment = Enum.TextXAlignment.Left
    local d = Instance.new("TextLabel", popup)
    d.Size = UDim2.new(1, -30, 0, 70) d.Position = UDim2.new(0, 15, 0, 45)
    d.BackgroundTransparency = 1 d.Text = desc d.Font = CurrentFont d.TextSize = 13
    d.TextColor3 = Color3.fromRGB(180, 180, 180) d.TextXAlignment = Enum.TextXAlignment.Left
    d.TextYAlignment = Enum.TextYAlignment.Top d.TextWrapped = true
    local inputBox
    if showInput then
        local holder = Instance.new("Frame", popup)
        holder.Size = UDim2.new(1, -30, 0, 35) holder.Position = UDim2.new(0, 15, 0, 120)
        holder.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
        Instance.new("UICorner", holder).CornerRadius = UDim.new(0, 6)
        inputBox = Instance.new("TextBox", holder)
        inputBox.Size = UDim2.new(1, -20, 1, 0) inputBox.Position = UDim2.new(0, 10, 0, 0)
        inputBox.BackgroundTransparency = 1
        inputBox.Text = defaultInput or ""
        inputBox.PlaceholderText = "Config name"
        inputBox.Font = CurrentFont inputBox.TextSize = 14
        inputBox.TextColor3 = Color3.fromRGB(235, 235, 235)
        inputBox.PlaceholderColor3 = Color3.fromRGB(120, 120, 120)
        inputBox.TextXAlignment = Enum.TextXAlignment.Center
        inputBox.ClearTextOnFocus = false
    end
    local cancel = Instance.new("TextButton", popup)
    cancel.Size = UDim2.new(0, 140, 0, 38) cancel.Position = UDim2.new(0.5, -145, 1, -50)
    cancel.BackgroundColor3 = Color3.fromRGB(20, 20, 20) cancel.Text = "Cancel"
    cancel.Font = CurrentFont cancel.TextSize = 14 cancel.TextColor3 = Color3.fromRGB(255, 255, 255)
    cancel.AutoButtonColor = false
    Instance.new("UICorner", cancel).CornerRadius = UDim.new(0, 8)
    local confirm = Instance.new("TextButton", popup)
    confirm.Size = UDim2.new(0, 140, 0, 38) confirm.Position = UDim2.new(0.5, 5, 1, -50)
    confirm.BackgroundColor3 = Color3.fromRGB(255, 0, 0) confirm.Text = confirmText
    confirm.Font = CurrentFont confirm.TextSize = 14 confirm.TextColor3 = Color3.fromRGB(255, 255, 255)
    confirm.AutoButtonColor = false
    Instance.new("UICorner", confirm).CornerRadius = UDim.new(0, 8)
    cancel.MouseButton1Click:Connect(function() popup:Destroy() end)
    confirm.MouseButton1Click:Connect(function()
        local newName = inputBox and SanitizeName(inputBox.Text) or nil
        popup:Destroy()
        if onConfirm then onConfirm(newName) end
    end)
end

local function CreateSaveButton(parent, text, size)
    local btn = Instance.new("TextButton", parent)
    btn.Size = size
    btn.BackgroundColor3 = Color3.fromRGB(5, 5, 5)
    btn.BorderSizePixel = 0
    btn.Text = text
    btn.Font = CurrentFont
    btn.TextSize = 12
    btn.TextColor3 = Color3.fromRGB(235, 235, 235)
    btn.AutoButtonColor = false
    btn.TextWrapped = true
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
    btn.MouseEnter:Connect(function()
        TweenService:Create(btn, TweenInfo.new(0.15), {BackgroundColor3 = Color3.fromRGB(18, 18, 18)}):Play()
    end)
    btn.MouseLeave:Connect(function()
        TweenService:Create(btn, TweenInfo.new(0.15), {BackgroundColor3 = Color3.fromRGB(5, 5, 5)}):Play()
    end)
    return btn
end

local row1 = Instance.new("Frame", contentSave)
row1.LayoutOrder = 4
row1.Size = UDim2.new(1, -12, 0, 32)
row1.BackgroundTransparency = 1
local row1Layout = Instance.new("UIListLayout", row1)
row1Layout.FillDirection = Enum.FillDirection.Horizontal
row1Layout.Padding = UDim.new(0, 6)
local btnCreate = CreateSaveButton(row1, "Create config", UDim2.new(0.5, -3, 1, 0))
local btnLoad = CreateSaveButton(row1, "Load config", UDim2.new(0.5, -3, 1, 0))

local row2 = Instance.new("Frame", contentSave)
row2.LayoutOrder = 5
row2.Size = UDim2.new(1, -12, 0, 32)
row2.BackgroundTransparency = 1
local row2Layout = Instance.new("UIListLayout", row2)
row2Layout.FillDirection = Enum.FillDirection.Horizontal
row2Layout.Padding = UDim.new(0, 6)
local btnOver = CreateSaveButton(row2, "Overwrite config", UDim2.new(0.5, -3, 1, 0))
local btnDel = CreateSaveButton(row2, "Delete config", UDim2.new(0.5, -3, 1, 0))

btnCreate.MouseButton1Click:Connect(function()
    local name = SanitizeName(nameBox.Text)
    if name == "" then pcall(function() Notify("Save System", "Escreva um nome primeiro!", 3) end) return end
    if isfile and isfile("FTF_Eclipse/configs/"..name..".json") then pcall(function() Notify("Save System", "Já existe! Use Overwrite.", 3) end) return end
    local ok, err = WriteConfig(name, GatherAll())
    if not ok then
        pcall(function() Notify("Save System", "Falha ao salvar! ("..tostring(err)..")", 3) end)
        return
    end
    SelectedConfig = name
    dropLabel.Text = "Config: "..name
    nameBox.Text = ""
    RefreshDropdown()
    pcall(function() Notify("Save System", "Config '"..name.."' criada!", 3) end)
end)

btnLoad.MouseButton1Click:Connect(function()
    if not SelectedConfig then pcall(function() Notify("Save System", "Selecione uma config no dropdown!", 3) end) return end
    ShowConfirm("Load config", 'Are you sure you want to load "'..SelectedConfig..'"? Your current settings will be overwritten.', "Load", function()
        local ok, data = pcall(function() return HttpService:JSONDecode(readfile("FTF_Eclipse/configs/"..SelectedConfig..".json")) end)
        if ok and data then ApplyAllLoaded(data) pcall(function() Notify("Save System", "Config '"..SelectedConfig.."' carregada!", 3) end)
        else pcall(function() Notify("Save System", "Arquivo corrompido!", 3) end) end
    end)
end)

btnOver.MouseButton1Click:Connect(function()
    if not SelectedConfig then pcall(function() Notify("Save System", "Selecione uma config no dropdown!", 3) end) return end
    local oldName = SelectedConfig
    ShowConfirm("Overwrite config", 'Overwrite "'..oldName..'" with your current settings? You can change the name below.', "Overwrite", function(newName)
        if not newName or newName == "" then
            pcall(function() Notify("Save System", "Escreva um nome primeiro!", 3) end)
            return
        end
        if newName ~= oldName then
            if isfile and isfile("FTF_Eclipse/configs/"..newName..".json") then
                pcall(function() Notify("Save System", "Já existe! Use outro nome.", 3) end)
                return
            end
            local ok, err = WriteConfig(newName, GatherAll())
            if not ok then
                pcall(function() Notify("Save System", "Falha ao salvar! ("..tostring(err)..")", 3) end)
                return
            end
            pcall(function() delfile("FTF_Eclipse/configs/"..oldName..".json") end)
            SelectedConfig = newName
            dropLabel.Text = "Config: "..newName
            RefreshDropdown()
            pcall(function() Notify("Save System", "Config renomeada para '"..newName.."'!", 3) end)
        else
            local ok, err = WriteConfig(oldName, GatherAll())
            if not ok then
                pcall(function() Notify("Save System", "Falha ao salvar! ("..tostring(err)..")", 3) end)
                return
            end
            pcall(function() Notify("Save System", "Config '"..oldName.."' atualizada!", 3) end)
        end
    end, true, oldName)
end)

btnDel.MouseButton1Click:Connect(function()
    if not SelectedConfig then pcall(function() Notify("Save System", "Selecione uma config no dropdown!", 3) end) return end
    ShowConfirm("Delete config", 'Are you sure to delete "'..SelectedConfig..'"? You won\'t be able to recover it and you will have to create it again.', "Delete", function()
        pcall(function() delfile("FTF_Eclipse/configs/"..SelectedConfig..".json") end)
        pcall(function() Notify("Save System", "Config '"..SelectedConfig.."' deletada!", 3) end)
        SelectedConfig = nil
        dropLabel.Text = "Config: ---"
        RefreshDropdown()
    end)
end)

    local MEU_CODIGO = [[
    loadstring(game:HttpGet("https://raw.githubusercontent.com/EdgeIY/infiniteyield/master/source"))()
    ]]

    local function CreateAnimatedButton(parent, text)
        local btn = Instance.new("TextButton", parent)
        btn.Size = UDim2.new(1, 0, 0, 38)
        btn.BackgroundColor3 = Color3.fromRGB(5, 5, 5)
        btn.Text = ""
        btn.AutoButtonColor = false
        btn.ClipsDescendants = true
        btn.ZIndex = 5
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
        local stroke = Instance.new("UIStroke", btn)
        stroke.Color = Color3.fromRGB(70, 70, 70)
        stroke.Thickness = 1

        local label = Instance.new("TextLabel", btn)
        label.Size = UDim2.new(1, 0, 1, 0)
        label.BackgroundTransparency = 1
        label.Text = text
        label.Font = CurrentFont or Enum.Font.GothamBold
        label.TextSize = 14
        label.TextColor3 = Color3.fromRGB(255, 255, 255)
        label.ZIndex = 6

        btn.MouseButton1Down:Connect(function()
            TweenService:Create(btn, TweenInfo.new(0.1), {Size = UDim2.new(1, -6, 0, 34), BackgroundColor3 = Color3.fromRGB(60, 60, 60)}):Play()
            TweenService:Create(label, TweenInfo.new(0.1), {TextSize = 13}):Play()
        end)
        btn.MouseButton1Up:Connect(function()
            TweenService:Create(btn, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Size = UDim2.new(1, 0, 0, 38), BackgroundColor3 = Color3.fromRGB(25, 25, 25)}):Play()
            TweenService:Create(label, TweenInfo.new(0.25), {TextSize = 14}):Play()
        end)

        btn.MouseButton1Click:Connect(function()
            local ripple = Instance.new("Frame", btn)
            ripple.AnchorPoint = Vector2.new(0.5, 0.5)
            ripple.Position = UDim2.new(0.5, 0, 0.5, 0)
            ripple.Size = UDim2.new(0, 10, 0, 10)
            ripple.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            ripple.BackgroundTransparency = 0.5
            ripple.BorderSizePixel = 0
            ripple.ZIndex = 7
            Instance.new("UICorner", ripple).CornerRadius = UDim.new(1, 0)
            TweenService:Create(ripple, TweenInfo.new(0.5), {Size = UDim2.new(1.5, 0, 1.5, 0), BackgroundTransparency = 1}):Play()
            game:GetService("Debris"):AddItem(ripple, 0.5)

            local oldText = label.Text
            label.Text = "Carregando..."
            TweenService:Create(btn, TweenInfo.new(0.2), {BackgroundColor3 = Color3.fromRGB(0, 170, 80)}):Play()
            task.wait(0.25)
            TweenService:Create(btn, TweenInfo.new(0.3), {BackgroundColor3 = Color3.fromRGB(25, 25, 25)}):Play()
            label.Text = "Carregado ✓"
            task.wait(0.8)
            label.Text = oldText

            local ok, err = pcall(function()
                loadstring(MEU_CODIGO)()
            end)
            if not ok then
                label.Text = "Erro!"
                warn("Erro:", err)
                task.wait(1)
                label.Text = oldText
            end
        end)
        return btn
    end

    CreateAnimatedButton(contentStats, "Inifine Yield")

    local TweenService = game:GetService("TweenService")
    local BUG_WEBHOOK_URL = "https://discord.com/api/webhooks/1577130898430632007/NQuPU56er97skxEKd8JPtXiRXsXJB-iwinNpMGrAwHtmpl2i9-TtJmbpmlXCtOtdJDkt"

    local boxBug, contentBug = CreateGroupbox(container, "Report Bug")

    local bugHolder = Instance.new("Frame", contentBug)
    bugHolder.Size = UDim2.new(1, 0, 0, 235)
    bugHolder.BackgroundTransparency = 1
    bugHolder.ClipsDescendants = false

    local bugBox = Instance.new("Frame", bugHolder)
    bugBox.Size = UDim2.new(1, 0, 0, 225)
    bugBox.BackgroundColor3 = Color3.fromRGB(14, 14, 14)
    bugBox.ClipsDescendants = false
    Instance.new("UICorner", bugBox).CornerRadius = UDim.new(0, 8)

    local bugTop = Instance.new("Frame", bugBox)
    bugTop.Size = UDim2.new(1, -20, 0, 24)
    bugTop.Position = UDim2.new(0, 10, 0, 12)
    bugTop.BackgroundTransparency = 1

    local warningIcon = Instance.new("ImageLabel", bugTop)
    warningIcon.Size = UDim2.new(0, 20, 0, 20)
    warningIcon.Position = UDim2.new(0, 0, 0, 2)
    warningIcon.BackgroundTransparency = 1
    warningIcon.Image = "rbxassetid://18576886056"
    warningIcon.ScaleType = Enum.ScaleType.Fit

    local bugTitle = Instance.new("TextLabel", bugTop)
    bugTitle.Size = UDim2.new(1, -52, 0, 24)
    bugTitle.Position = UDim2.new(0, 26, 0, 0)
    bugTitle.BackgroundTransparency = 1
    bugTitle.Text = "Report Bug"
    bugTitle.Font = CurrentFont
    bugTitle.TextSize = 14
    bugTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
    bugTitle.TextXAlignment = Enum.TextXAlignment.Left

    local bugIcon = Instance.new("ImageLabel", bugTop)
    bugIcon.Size = UDim2.new(0, 22, 0, 22)
    bugIcon.Position = UDim2.new(1, -22, 0, 1)
    bugIcon.BackgroundTransparency = 1
    bugIcon.Image = "rbxassetid://7562374548"
    bugIcon.ScaleType = Enum.ScaleType.Fit

    local bugDesc = Instance.new("TextLabel", bugBox)
    bugDesc.Size = UDim2.new(1, -20, 0, 34)
    bugDesc.Position = UDim2.new(0, 10, 0, 40)
    bugDesc.BackgroundTransparency = 1
    bugDesc.Text = "Encontrou algum erro, bug ou problema no script? Envie sua mensagem para nos ajudar a melhorar!"
    bugDesc.Font = CurrentFont
    bugDesc.TextSize = 11
    bugDesc.TextColor3 = Color3.fromRGB(170, 170, 170)
    bugDesc.TextXAlignment = Enum.TextXAlignment.Left
    bugDesc.TextYAlignment = Enum.TextYAlignment.Top
    bugDesc.TextWrapped = true

    local bugInput = Instance.new("TextBox", bugBox)
    bugInput.Size = UDim2.new(1, -20, 0, 90)
    bugInput.Position = UDim2.new(0, 10, 0, 78)
    bugInput.BackgroundColor3 = Color3.fromRGB(28, 28, 28)
    bugInput.PlaceholderText = "Descreva o bug..."
    bugInput.Text = ""
    bugInput.Font = CurrentFont
    bugInput.TextSize = 12
    bugInput.TextColor3 = Color3.fromRGB(255, 255, 255)
    bugInput.PlaceholderColor3 = Color3.fromRGB(120, 120, 120)
    bugInput.TextXAlignment = Enum.TextXAlignment.Left
    bugInput.TextYAlignment = Enum.TextYAlignment.Top
    bugInput.TextWrapped = true
    bugInput.MultiLine = true
    bugInput.ClearTextOnFocus = false
    bugInput.ZIndex = 1
    Instance.new("UICorner", bugInput).CornerRadius = UDim.new(0, 6)

    local bugPad = Instance.new("UIPadding", bugInput)
    bugPad.PaddingLeft = UDim.new(0, 10)
    bugPad.PaddingRight = UDim.new(0, 10)
    bugPad.PaddingTop = UDim.new(0, 10)
    bugPad.PaddingBottom = UDim.new(0, 8)

    local btnRow = Instance.new("Frame", bugBox)
    btnRow.Size = UDim2.new(1, -20, 0, 36)
    btnRow.Position = UDim2.new(0, 10, 0, 178)
    btnRow.BackgroundTransparency = 1
    btnRow.ZIndex = 10

    local btnLayout = Instance.new("UIListLayout", btnRow)
    btnLayout.FillDirection = Enum.FillDirection.Horizontal
    btnLayout.Padding = UDim.new(0, 8)

    local function AddClickAnim(btn, icon, txt)
        local defaultBg = Color3.fromRGB(28, 28, 28)
        local defaultFg = Color3.fromRGB(255, 255, 255)
        local pressInfo = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
        local backInfo = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

        btn.MouseButton1Down:Connect(function()
            TweenService:Create(btn, pressInfo, { BackgroundColor3 = Color3.fromRGB(255, 255, 255) }):Play()
            TweenService:Create(icon, pressInfo, { ImageColor3 = Color3.fromRGB(0, 0, 0) }):Play()
            TweenService:Create(txt, pressInfo, { TextColor3 = Color3.fromRGB(0, 0, 0) }):Play()
        end)

        local function voltar()
            TweenService:Create(btn, backInfo, { BackgroundColor3 = defaultBg }):Play()
            TweenService:Create(icon, backInfo, { ImageColor3 = defaultFg }):Play()
            TweenService:Create(txt, backInfo, { TextColor3 = defaultFg }):Play()
        end
        btn.MouseButton1Up:Connect(voltar)
        btn.MouseLeave:Connect(voltar)
    end

    local limparBtn = Instance.new("TextButton", btnRow)
    limparBtn.Size = UDim2.new(0.5, -4, 1, 0)
    limparBtn.BackgroundColor3 = Color3.fromRGB(28, 28, 28)
    limparBtn.Text = ""
    limparBtn.AutoButtonColor = false
    limparBtn.ZIndex = 11
    Instance.new("UICorner", limparBtn).CornerRadius = UDim.new(0, 6)

    local limparText = Instance.new("TextLabel", limparBtn)
    limparText.Size = UDim2.new(1, -38, 1, 0)
    limparText.Position = UDim2.new(0, 10, 0, 0)
    limparText.BackgroundTransparency = 1
    limparText.Text = "Limpar"
    limparText.Font = CurrentFont
    limparText.TextSize = 12
    limparText.TextColor3 = Color3.fromRGB(255, 255, 255)
    limparText.TextXAlignment = Enum.TextXAlignment.Left
    limparText.ZIndex = 12

    local limparIcon = Instance.new("ImageLabel", limparBtn)
    limparIcon.Size = UDim2.new(0, 18, 0, 18)
    limparIcon.Position = UDim2.new(1, -28, 0.5, -9)
    limparIcon.BackgroundTransparency = 1
    limparIcon.Image = "rbxassetid://11768945414"
    limparIcon.ScaleType = Enum.ScaleType.Fit
    limparIcon.ImageColor3 = Color3.fromRGB(255, 255, 255)
    limparIcon.ZIndex = 12

    AddClickAnim(limparBtn, limparIcon, limparText)

    local enviarBtn = Instance.new("TextButton", btnRow)
    enviarBtn.Size = UDim2.new(0.5, -4, 1, 0)
    enviarBtn.BackgroundColor3 = Color3.fromRGB(28, 28, 28)
    enviarBtn.Text = ""
    enviarBtn.AutoButtonColor = false
    enviarBtn.ZIndex = 11
    Instance.new("UICorner", enviarBtn).CornerRadius = UDim.new(0, 6)

    local enviarText = Instance.new("TextLabel", enviarBtn)
    enviarText.Size = UDim2.new(1, -38, 1, 0)
    enviarText.Position = UDim2.new(0, 10, 0, 0)
    enviarText.BackgroundTransparency = 1
    enviarText.Text = "Enviar"
    enviarText.Font = CurrentFont
    enviarText.TextSize = 12
    enviarText.TextColor3 = Color3.fromRGB(255, 255, 255)
    enviarText.TextXAlignment = Enum.TextXAlignment.Left
    enviarText.ZIndex = 12

    local enviarIcon = Instance.new("ImageLabel", enviarBtn)
    enviarIcon.Size = UDim2.new(0, 18, 0, 18)
    enviarIcon.Position = UDim2.new(1, -28, 0.5, -9)
    enviarIcon.BackgroundTransparency = 1
    enviarIcon.Image = "rbxassetid://109143352055085"
    enviarIcon.ScaleType = Enum.ScaleType.Fit
    enviarIcon.ImageColor3 = Color3.fromRGB(255, 255, 255)
    enviarIcon.ZIndex = 12

    AddClickAnim(enviarBtn, enviarIcon, enviarText)

    local bottomSpacer = Instance.new("Frame", container)
    bottomSpacer.Size = UDim2.new(1, 0, 0, 25)
    bottomSpacer.BackgroundTransparency = 1

    bugInput:GetPropertyChangedSignal("TextBounds"):Connect(function()
        local h = math.clamp(bugInput.TextBounds.Y + 16, 90, 150)
        bugInput.Size = UDim2.new(1, -20, 0, h)
        btnRow.Position = UDim2.new(0, 10, 0, bugInput.Position.Y.Offset + h + 10)
        bugBox.Size = UDim2.new(1, 0, 0, bugInput.Position.Y.Offset + h + 10 + 36 + 12)
        bugHolder.Size = UDim2.new(1, 0, 0, bugBox.Size.Y.Offset + 10)
    end)

    limparBtn.MouseButton1Click:Connect(function()
        bugInput.Text = ""
        bugInput:ReleaseFocus()
        task.wait(0.05)
        bugInput.Text = ""
    end)

    local bugSending = false
    enviarBtn.MouseButton1Click:Connect(function()
        if bugSending then return end
        if bugInput.Text == "" then return end
        bugSending = true
        local bugText = bugInput.Text
        task.spawn(function()
            local data = {
                username = "Mr. Robot",
                embeds = {{
                    title = "Bug Reported",
                    color = 0,
                    fields = {
                        { name = "Player", value = Player.Name .. " (" .. Player.DisplayName .. ")", inline = true },
                        { name = "ID", value = tostring(Player.UserId), inline = true },
                        { name = "Bug", value = bugText, inline = false },
                        { name = "Data", value = os.date("%d/%m/%Y %H:%M:%S"), inline = true },
                    }
                }}
            }
            local json = HttpService:JSONEncode(data)
            local req = (syn and syn.request) or http_request or request
            local ok = false
            if req then
                local res = req({ Url = BUG_WEBHOOK_URL, Method = "POST", Headers = { ["Content-Type"] = "application/json" }, Body = json })
                ok = res and (res.StatusCode == 200 or res.StatusCode == 204)
            else
                ok = pcall(function() HttpService:PostAsync(BUG_WEBHOOK_URL, json, Enum.HttpContentType.ApplicationJson) end)
            end
            bugSending = false
            if ok then bugInput.Text = "" end
        end)
    end)
end

local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local currentLanguage = getgenv().FTF_Language or "EN"
getgenv().FTF_Language = currentLanguage

local Translation = {
	EN = {
		Search = "Search...",
		Highlights = "Highlights", Visual = "Visual", Progress = "Progress",
		Textures = "Textures", Fog = "Fog", AutoFarm = "Auto Farm",
		Advanced = "Advanced", Sounds = "Sounds", VisualSkins = "Visual Skins",
		Teleport = "Teleport", Setting = "Setting", Settings = "Settings",
		ObjectsFeatures = "Objects Features",
		ESPsFeatures = "ESPs Features",
		SettingsHighlights = "Settings Highlights",
		ColorCustomization = "Color Customization",
		OutlineCustomization = "Outline Customization",
		Computer = "Computer", Capsule = "Capsule", Exit = "Exit", Door = "Door",
		Fill = "Fill", Outline = "Outline",
		Charms = "Charms", Square = "Square", TraceLine = "Trace Line", BeastGlowUp = "Beast GlowUp",
		BeastFillColor = "Beast Fill Color", SurvivorFillColor = "Survivor Fill Color",
		ComputerFillColor = "Computer Fill Color", DoorFillColor = "Door Fill Color",
		FreezepodFillColor = "Freezepod Fill Color",
		BeastOutline = "Beast Outline", SurvivorOutline = "Survivor Outline",
		ComputerOutline = "Computer Outline", FreezepodOutline = "Freezepod Outline",
		DoorOutline = "Door Outline", CharmsSurvivor = "Charms Survivor", CharmsBeast = "Charms Beast",
		ResetAllOutline = "Reset All Outline", ResetAllFill = "Reset All Fill",
		Survivor = "Survivor", Beast = "Beast",
		BeastUntiePlayer = "Beast Untie Player", AntiRagdoll = "Anti Ragdoll",
		SlowBeast = "Slow Beast", SlowBeastRunner = "Slow Beast Runner",
		BeastAbility = "Beast Ability", BeastPowerNotify = "Beast Power Notify",
		TouchFling = "Touch Fling", MacroWallHop = "Macro WallHop",
		CameraMode = "Camera Mode", Noclip = "Noclip", AutoHitBeast = "Auto Hit Beast",
		AutoHitRange = "Auto Hit Range", AutoHitDelay = "Auto Hit Delay",
		CrawlBeast = "Crawl Beast", AutoTieAura = "Auto Tie aura", AutoTieAfterHit = "Auto Tie After Hit",
		Transparency = "Transparency",
		PlayerSpoof = "Player Spoof", HideUsername = "Hide Username",
		Username = "Username", Level = "Level", Icon = "Icon", None = "None",
		IconDefault = "Icon: Default", TargetNick = "Target Nick", Nick = "Nick",
		Camera = "Camera", EnableFOV = "Enable FOV", FieldOfView = "Field Of View",
		Stretch065 = "Stretch 0.65", Stretch07 = "Stretch 0.7",
		Sensitivity = "Sensitivity", SensitivityX = "Sensitivity X", SensitivityY = "Sensitivity Y",
		ResetX = "Reset X", ResetY = "Reset Y",
		ActionTimers = "Action Timers", ComputerProgress = "Computer Progress",
		ExitDoorTimer = "Exit Door Timer", DoorTimer = "Door Timer",
		LifeTimer = "Life Timer", Walkspeed = "Walkspeed",
		TimerColors = "Timer Colors", ComputerColor = "Computer Color",
		ExitDoorColor = "Exit Door Color", DoorTimerColor = "Door Timer Color",
		LifeTimerColor = "Life Timer Color", WalkspeedColor = "Walkspeed Color",
		ResetTimerColors = "Reset Timer Colors",
		BeastIndicators = "Beast Indicators", GetUpTimer = "GetUp Timer",
		BeastPower = "Beast Power", BeastPowerV2 = "Beast Power V2",
		BeastSpawnTimer = "Beast Spawn Timer", IndicatorsColors = "Indicators Colors",
		GetUpColor = "GetUp Color", BeastPowerColor = "Beast Power Color",
		BeastPowerV2Color = "Beast Power V2 Color", BeastSpawnColor = "Beast Spawn Color",
		ResetIndicatorsColors = "Reset Indicators Colors",
		MapTextures = "Map Textures", WhiteBricks = "White Bricks",
		SnowMap = "Snow Map", RemoveTextures = "Remove Textures",
		MinecraftTexture = "Minecraft Texture", DoubleJumpEffect = "Double Jump Effect",
		EnterTextureID = "Enter Texture ID...", Apply = "Apply",
		FPSSetting = "FPS Setting", FPSBoost = "FPS Boost",
		GrayCharacter = "Gray Character", Crosshair = "Crosshair",
		ButtonJump = "Button Jump", Default = "Default",
		Calibration = "Calibration", EnableCalibration = "Enable Calibration",
		Brightness = "Brightness", Contrast = "Contrast", Saturation = "Saturation",
		Exposure = "Exposure", Temperature = "Temperature", Blur = "Blur",
		ResetAll = "Reset All", Shaders = "Shaders", EnableShaders = "Enable Shaders",
		Preset = "Preset", ResetShaders = "Reset Shaders",
		Morning = "Morning", Midday = "Midday", Afternoon = "Afternoon",
		Evening = "Evening", Night = "Night", Midnight = "Midnight",
		FogSettings = "Fog Settings", BlackFog = "Black Fog", GrayFog = "Gray Fog", NoFog = "No Fog",
		EnableFogMode = "Enable Fog Mode", FogColor = "Fog Color",
		Flashlight = "Flashlight", FlashlightIntensity = "Flashlight Intensity",
		Character = "Character", EnableWalkSpeed = "Enable WalkSpeed",
		EnableFatigue = "Enable Fatigue", FatigueDelay = "Fatigue Delay",
		FatigueDuration = "Fatigue Duration", FatigueSpeed = "Fatigue Speed",
		EnableHighJump = "Enable High Jump", JumpPower = "Jump Power",
		EnableCrawl = "Enable Crawl", CrawlSpeed = "Crawl Speed",
		JumpClassic = "Jump & Classic", EnableClassicThumbstick = "Enable Classic Thumbstick",
		ThumbstickX = "Thumbstick X", ThumbstickY = "Thumbstick Y",
		EnableJumpButton = "Enable Jump Button",
		JumpX = "Jump X", JumpY = "Jump Y", JumpScale = "Jump Scale",
		AutoTieRange = "Auto Tie Range",
		HitAura = "Hit Aura", HitAuraRange = "Hit Aura Range",
		EnableHitbox = "Enable Hitbox", HideHitbox = "Hide Hitbox",
		HitboxX = "Hitbox X", HitboxY = "Hitbox Y", HitboxZ = "Hitbox Z",
		ButtonEButtonC = "Button E & Button C",
		EnableEButton = "Enable E Button",
		EX = "E X", EY = "E Y", ESize = "E Size",
		EnableCButton = "Enable C Button",
		CX = "C X", CY = "C Y", CSize = "C Size",
		Volume = "Volume", FootSteps = "FootSteps",
		Jump = "Jump", Fall = "Fall",
		ResetVolumes = "Reset Volumes", ResetSounds = "Reset Sounds",
		MuteSystem = "Mute System",
		MuteYourFootsteps = "Mute Your Footsteps",
		MuteYourJump = "Mute Your Jump",
		MuteYourFall = "Mute Your Fall",
		MuteHitSound = "Mute Hit Sound",
		StepDistance = "Step Distance",
		MinDistance = "Min Distance", MaxDistance = "Max Distance",
		RollOff = "RollOff", ResetDistance = "Reset Distance",
		MusicPlayer = "Music Player", MusicVolume = "Music Volume",
		Select = "Select", Play = "Play",
		SkinChanger = "Skin Changer",
		UsernamePlaceholder = "Username...",
		MapObjects = "Map Objects",
		TPComputer = "TP Computer",
		TPExitdoor = "TP Exitdoor",
		TPFreezepods = "TP Freezepods",
		TPCrystalCove = "TP Crystal Cove",
		TPBeastCave = "TP Beast Cave",
		TPMap = "TP Map",
		Extras = "Extras",
		TeleportToBeast = "Teleport to Beast",
		ResetCharacter = "Reset Character",
		ServerRejoin = "Server Rejoin",
		RandomServers = "Random Servers",
		PlayersTeleport = "Players Teleport",
		Update = "Update",
		Appearance = "Appearance",
		UIBackground = "UI Background",
		CustomBackgroundID = "Custom Background ID",
		UIFont = "UI Font",
		ShineColor = "Shine Color",
		TouchScreenInterface = "Touch Screen Interface",
		ShowFPS = "Show FPS",
		Configuration = "Configuration",
		ShowPing = "Show Ping",
		ShowCPU = "Show CPU",
		TextBoxLabel = "TextBox",
		ThanksFooter = "FTF Eclipse V3.4 Mobile | Thank you for using FTF Eclipse.",
		SaveSystem = "Save System",
		Config = "Config",
		ConfigName = "Config name",
		NoConfigSaved = "No config saved",
		CreateConfig = "Create config",
		LoadConfig = "Load config",
		OverwriteConfig = "Overwrite config",
		DeleteConfig = "Delete config",
		Cancel = "Cancel",
		Delete = "Delete",
		Load = "Load",
		Overwrite = "Overwrite",
		LoadConfigTitle = "Load config",
		LoadConfigDesc = "Are you sure you want to load this config? Your current settings will be overwritten.",
		OverwriteConfigTitle = "Overwrite config",
		OverwriteConfigDesc = "Overwrite this config with your current settings?",
		DeleteConfigTitle = "Delete config",
		DeleteConfigDesc = "Are you sure to delete this config? You won't be able to recover it and you will have to create it again.",
		SelectConfigFirst = "Select a config in the dropdown!",
		WriteNameFirst = "Write a name first!",
		AlreadyExists = "Already exists! Use Overwrite.",
		ConfigCreated = "Config created!",
		ConfigLoaded = "Config loaded!",
		ConfigUpdated = "Config updated!",
		ConfigDeleted = "Config deleted!",
		Announcement = "Announcement",
		WhatsNew = "What's New",
		GotIt = "Got it",
		Close = "Close",
		Dismiss = "Dismiss",
		OK = "OK", Yes = "Yes", No = "No", Confirm = "Confirm",
		Back = "Back", Next = "Next", Done = "Done", Save = "Save", Reset = "Reset",
		Enable = "Enable", Disable = "Disable", Open = "Open",
		Copy = "Copy", Paste = "Paste", Edit = "Edit",
		BundleChanger = "Bundle Changer",
		AccessoriesChanger = "Accessories Changer",
		BundleIDPlaceholder = "Bundle ID (Ex: 201)...",
		AccessoryIDPlaceholder = "Asset/Accessory ID...",
		TargetPlayerSelect = "Target Player: Select...",
		TargetPlayer = "Target: ",
		ResetSkinCharacter = "Reset Skin Character",
		SkinFound = "SKIN FOUND",
		ApplySkin = "Apply Skin",
		UserNotFound = "User not found",
		Applying = "Applying: ",
		Applied = "Applied: ",
		FailedLoadBundle = "Failed to load bundle",
		BundleNoOutfit = "Bundle has no outfit",
		FailedLoadLeg = "Failed to load leg",
		LegNotFound = "Leg not found",
		Removed = "Removed: ",
		FailedLoadItem = "Failed to load item ID: ",
		AccessoryEquipped = "Accessory Equipped!",
		ToolEquipped = "Tool Equipped!",
		InvalidBundleID = "Enter a valid Bundle ID.",
		InvalidAssetID = "Enter a valid Asset ID.",
		FailedApplySkin = "Failed to apply skin",
		NoPlayer = "No player",
	},
	PT = {
		Search = "Pesquisar...",
		Highlights = "Destaques", Visual = "Visual", Progress = "Progresso",
		Textures = "Texturas", Fog = "Nevoeiro", AutoFarm = "Farm Automático",
		Advanced = "Avançado", Sounds = "Sons", VisualSkins = "Skins Visuais",
		Teleport = "Teleporte", Setting = "Configuração", Settings = "Configurações",
		ObjectsFeatures = "Recursos dos Objetos",
		ESPsFeatures = "Recursos de ESP",
		SettingsHighlights = "Configurações de Destaques",
		ColorCustomization = "Personalização de Cor",
		OutlineCustomization = "Personalização do Contorno",
		Computer = "Computador", Capsule = "Cápsula", Exit = "Saída", Door = "Porta",
		Fill = "Preencher", Outline = "Contorno",
		Charms = "Amuletos", Square = "Quadrado", TraceLine = "Linha", BeastGlowUp = "Brilho Fera",
		BeastFillColor = "Preencher Fera",
		SurvivorFillColor = "Preencher Sobreviv.",
		ComputerFillColor = "Preencher Computador",
		DoorFillColor = "Preencher Porta",
		FreezepodFillColor = "Preencher Freezepod",
		BeastOutline = "Contorno Fera",
		SurvivorOutline = "Contorno Sobreviv.",
		ComputerOutline = "Contorno Computador",
		FreezepodOutline = "Contorno Freezepod",
		DoorOutline = "Contorno Porta",
		CharmsSurvivor = "Amuletos Sobreviv.",
		CharmsBeast = "Amuletos Fera",
		ResetAllOutline = "Resetar Contorno",
		ResetAllFill = "Resetar Preencher",
		Survivor = "Sobrevivente", Beast = "Fera",
		BeastUntiePlayer = "Desamarrar Jogador",
		AntiRagdoll = "Anti Ragdoll",
		SlowBeast = "Lentidão Fera",
		SlowBeastRunner = "Lentidão Corredor",
		BeastAbility = "Habilidade Fera",
		BeastPowerNotify = "Aviso Poder Fera",
		TouchFling = "Toque Arremesso",
		MacroWallHop = "Macro WallHop",
		CameraMode = "Modo Câmera",
		Noclip = "Atravessar",
		AutoHitBeast = "Auto Hit Fera",
		AutoHitRange = "Alcance Hit",
		AutoHitDelay = "Delay Hit",
		CrawlBeast = "Rastejar Fera",
		AutoTieAura = "Auto Amarrar Aura",
		AutoTieAfterHit = "Amarrar Após Hit",
		Transparency = "Transparência",
		PlayerSpoof = "Falsificar Jogador", HideUsername = "Ocultar Nome",
		Username = "Nome de Usuário", Level = "Nível", Icon = "Ícone", None = "Nenhum",
		IconDefault = "Ícone: Padrão", TargetNick = "Apelido Alvo", Nick = "Apelido",
		Camera = "Câmera", EnableFOV = "Ativar FOV", FieldOfView = "Campo de Visão",
		Stretch065 = "Alongar 0.65", Stretch07 = "Alongar 0.7",
		Sensitivity = "Sensibilidade", SensitivityX = "Sensibilidade X", SensitivityY = "Sensibilidade Y",
		ResetX = "Resetar X", ResetY = "Resetar Y",
		ActionTimers = "Temporizadores de Ação",
		ComputerProgress = "Progresso Computador",
		ExitDoorTimer = "Timer Porta Saída",
		DoorTimer = "Timer Porta",
		LifeTimer = "Timer de Vida",
		Walkspeed = "Velocidade",
		TimerColors = "Cores do Timer",
		ComputerColor = "Cor Computador",
		ExitDoorColor = "Cor Porta Saída",
		DoorTimerColor = "Cor Timer Porta",
		LifeTimerColor = "Cor Timer Vida",
		WalkspeedColor = "Cor Velocidade",
		ResetTimerColors = "Resetar Cores Timer",
		BeastIndicators = "Indicadores da Fera",
		GetUpTimer = "Timer Levantar",
		BeastPower = "Poder da Fera",
		BeastPowerV2 = "Poder da Fera V2",
		BeastSpawnTimer = "Timer Spawn Fera",
		IndicatorsColors = "Cores Indicadores",
		GetUpColor = "Cor Levantar",
		BeastPowerColor = "Cor Poder Fera",
		BeastPowerV2Color = "Cor Poder Fera V2",
		BeastSpawnColor = "Cor Spawn Fera",
		ResetIndicatorsColors = "Resetar Cores Indicadores",
		MapTextures = "Texturas do Mapa",
		WhiteBricks = "Tijolos Brancos",
		SnowMap = "Mapa de Neve",
		RemoveTextures = "Remover Texturas",
		MinecraftTexture = "Textura Minecraft",
		DoubleJumpEffect = "Efeito Pulo Duplo",
		EnterTextureID = "Digite o ID da Textura...",
		Apply = "Aplicar",
		FPSSetting = "Config. de FPS",
		FPSBoost = "Boost de FPS",
		GrayCharacter = "Personagem Cinza",
		Crosshair = "Mira",
		ButtonJump = "Botão de Pulo",
		Default = "Padrão",
		Calibration = "Calibração",
		EnableCalibration = "Ativar Calibração",
		Brightness = "Brilho",
		Contrast = "Contraste",
		Saturation = "Saturação",
		Exposure = "Exposição",
		Temperature = "Temperatura",
		Blur = "Desfoque",
		ResetAll = "Resetar Tudo",
		Shaders = "Shaders",
		EnableShaders = "Ativar Shaders",
		Preset = "Predefinição",
		ResetShaders = "Resetar Shaders",
		Morning = "Manhã", Midday = "Meio-dia", Afternoon = "Tarde",
		Evening = "Entardecer", Night = "Noite", Midnight = "Meia-noite",
		FogSettings = "Config. de Névoa",
		BlackFog = "Névoa Preta", GrayFog = "Névoa Cinza", NoFog = "Sem Névoa",
		EnableFogMode = "Ativar Modo Névoa",
		FogColor = "Cor da Névoa",
		Flashlight = "Lanterna",
		FlashlightIntensity = "Intensidade Lanterna",
		Character = "Personagem",
		EnableWalkSpeed = "Ativar Velocidade",
		EnableFatigue = "Ativar Cansaço",
		FatigueDelay = "Delay do Cansaço",
		FatigueDuration = "Duração do Cansaço",
		FatigueSpeed = "Velocidade Cansaço",
		EnableHighJump = "Ativar Pulo Alto",
		JumpPower = "Força do Pulo",
		EnableCrawl = "Ativar Rastejar",
		CrawlSpeed = "Velocidade Rastejar",
		JumpClassic = "Pulo & Clássico",
		EnableClassicThumbstick = "Ativar Thumbstick Clássico",
		ThumbstickX = "Thumbstick X", ThumbstickY = "Thumbstick Y",
		EnableJumpButton = "Ativar Botão Pulo",
		JumpX = "Pulo X", JumpY = "Pulo Y", JumpScale = "Escala do Pulo",
		AutoTieRange = "Alcance Auto Amarrar",
		HitAura = "Aura de Hit", HitAuraRange = "Alcance Aura Hit",
		EnableHitbox = "Ativar Hitbox", HideHitbox = "Ocultar Hitbox",
		HitboxX = "Hitbox X", HitboxY = "Hitbox Y", HitboxZ = "Hitbox Z",
		ButtonEButtonC = "Botão E & Botão C",
		EnableEButton = "Ativar Botão E",
		EX = "E X", EY = "E Y", ESize = "Tamanho E",
		EnableCButton = "Ativar Botão C",
		CX = "C X", CY = "C Y", CSize = "Tamanho C",
		Volume = "Volume", FootSteps = "Passos",
		Jump = "Pulo", Fall = "Queda",
		ResetVolumes = "Resetar Volumes", ResetSounds = "Resetar Sons",
		MuteSystem = "Silenciar Sistema",
		MuteYourFootsteps = "Silenciar Seus Passos",
		MuteYourJump = "Silenciar Seu Pulo",
		MuteYourFall = "Silenciar Sua Queda",
		MuteHitSound = "Silenciar Som de Hit",
		StepDistance = "Distância de Passos",
		MinDistance = "Min Distância", MaxDistance = "Max Distância",
		RollOff = "RollOff", ResetDistance = "Reset Distância",
		MusicPlayer = "Tocador de Música", MusicVolume = "Volume da Música",
		Select = "Selecionar", Play = "Tocar",
		SkinChanger = "Trocador de Skin",
		UsernamePlaceholder = "Nome de usuário...",
		MapObjects = "Objetos do Mapa",
		TPComputer = "TP Computador",
		TPExitdoor = "TP Porta Saída",
		TPFreezepods = "TP Freezepods",
		TPCrystalCove = "TP Crystal Cove",
		TPBeastCave = "TP Caverna da Fera",
		TPMap = "TP Mapa",
		Extras = "Extras",
		TeleportToBeast = "Teleportar p/ Fera",
		ResetCharacter = "Resetar Personagem",
		ServerRejoin = "Reentrar no Servidor",
		RandomServers = "Servidores Aleatórios",
		PlayersTeleport = "Teleporte de Jogadores",
		Update = "Atualizar",
		Appearance = "Aparência",
		UIBackground = "Fundo da UI",
		CustomBackgroundID = "ID de Fundo Personalizado",
		UIFont = "Fonte da UI",
		ShineColor = "Cor do Brilho",
		TouchScreenInterface = "Interface Tela Touch",
		ShowFPS = "Mostrar FPS",
		Configuration = "Configuração",
		ShowPing = "Mostrar Ping",
		ShowCPU = "Mostrar CPU",
		TextBoxLabel = "Caixa de Texto",
		ThanksFooter = "FTF Eclipse V3.4 Mobile | Obrigado por usar FTF Eclipse.",
		SaveSystem = "Sistema de Save",
		Config = "Config",
		ConfigName = "Nome da config",
		NoConfigSaved = "Nenhuma config salva",
		CreateConfig = "Criar config",
		LoadConfig = "Carregar config",
		OverwriteConfig = "Sobrescrever config",
		DeleteConfig = "Deletar config",
		Cancel = "Cancelar",
		Delete = "Deletar",
		Load = "Carregar",
		Overwrite = "Sobrescrever",
		LoadConfigTitle = "Carregar config",
		LoadConfigDesc = "Tem certeza que quer carregar essa config? Suas configurações atuais serão substituídas.",
		OverwriteConfigTitle = "Sobrescrever config",
		OverwriteConfigDesc = "Sobrescrever essa config com suas configurações atuais?",
		DeleteConfigTitle = "Deletar config",
		DeleteConfigDesc = "Tem certeza que quer deletar essa config? Você não vai conseguir recuperar e terá que criar de novo.",
		SelectConfigFirst = "Selecione uma config no menu!",
		WriteNameFirst = "Escreva um nome primeiro!",
		AlreadyExists = "Já existe! Use Sobrescrever.",
		ConfigCreated = "Config criada!",
		ConfigLoaded = "Config carregada!",
		ConfigUpdated = "Config atualizada!",
		ConfigDeleted = "Config deletada!",
		Announcement = "Anúncio",
		WhatsNew = "Novidades",
		GotIt = "Entendi",
		Close = "Fechar",
		Dismiss = "Fechar",
		OK = "OK", Yes = "Sim", No = "Não", Confirm = "Confirmar",
		Back = "Voltar", Next = "Próximo", Done = "Pronto", Save = "Salvar", Reset = "Resetar",
		Enable = "Ativar", Disable = "Desativar", Open = "Abrir",
		Copy = "Copiar", Paste = "Colar", Edit = "Editar",
		BundleChanger = "Trocador de Bundle",
		AccessoriesChanger = "Trocador de Acessórios",
		BundleIDPlaceholder = "ID do Bundle (Ex: 201)...",
		AccessoryIDPlaceholder = "ID do Asset/Acessório...",
		TargetPlayerSelect = "Jogador Alvo: Selecionar...",
		TargetPlayer = "Alvo: ",
		ResetSkinCharacter = "Resetar Skin do Personagem",
		SkinFound = "SKIN ENCONTRADA",
		ApplySkin = "Aplicar Skin",
		UserNotFound = "Usuário não encontrado",
		Applying = "Aplicando: ",
		Applied = "Aplicado: ",
		FailedLoadBundle = "Falha ao carregar bundle",
		BundleNoOutfit = "Bundle sem outfit",
		FailedLoadLeg = "Falha ao carregar perna",
		LegNotFound = "Perna não encontrada",
		Removed = "Removido: ",
		FailedLoadItem = "Falha ao carregar item ID: ",
		AccessoryEquipped = "Acessório Equipado!",
		ToolEquipped = "Ferramenta Equipada!",
		InvalidBundleID = "Insira um ID de Bundle válido.",
		InvalidAssetID = "Insira um ID de Ativo válido.",
		FailedApplySkin = "Falha ao aplicar skin",
		NoPlayer = "Nenhum player",
	}
}

local TextToKey = {
	["Search..."] = "Search", ["Pesquisar..."] = "Search",
	["Highlights"] = "Highlights", ["Visual"] = "Visual", ["Progress"] = "Progress",
	["Textures"] = "Textures", ["Fog"] = "Fog",
	["Farm Automático"] = "AutoFarm", ["Auto Farm"] = "AutoFarm",
	["Advanced"] = "Advanced", ["Sounds"] = "Sounds", ["Visual Skins"] = "VisualSkins",
	["Teleport"] = "Teleport", ["Teleporte"] = "Teleport",
	["Setting"] = "Setting", ["Settings"] = "Settings",
	["Objects Features"] = "ObjectsFeatures", ["Recursos dos Objetos"] = "ObjectsFeatures", ["Objetos"] = "ObjectsFeatures",
	["ESPs Features"] = "ESPsFeatures", ["Recursos de ESP"] = "ESPsFeatures", ["ESPs"] = "ESPsFeatures",
	["Settings Highlights"] = "SettingsHighlights", ["Configurações de Destaques"] = "SettingsHighlights", ["Config. Destaques"] = "SettingsHighlights",
	["Color Customization"] = "ColorCustomization", ["Personalização de Cor"] = "ColorCustomization", ["Cores"] = "ColorCustomization",
	["Outline Customization"] = "OutlineCustomization", ["Personalização do Contorno"] = "OutlineCustomization", ["Contorno"] = "OutlineCustomization",
	["Computer"] = "Computer", ["Capsule"] = "Capsule",
	["Exit"] = "Exit", ["Door"] = "Door",
	["Fill"] = "Fill", ["Preenchimento"] = "Fill", ["Preencher"] = "Fill",
	["Outline"] = "Outline",
	["Charms"] = "Charms", ["Square"] = "Square",
	["Trace Line"] = "TraceLine", ["Beast GlowUp"] = "BeastGlowUp",
	["Beast Fill Color"] = "BeastFillColor", ["Cor de Preencher da Fera"] = "BeastFillColor",
	["Survivor Fill Color"] = "SurvivorFillColor", ["Cor de Preencher do Sobrevivente"] = "SurvivorFillColor",
	["Computer Fill Color"] = "ComputerFillColor", ["Cor de Preencher do Computador"] = "ComputerFillColor",
	["Door Fill Color"] = "DoorFillColor", ["Cor de Preencher da Porta"] = "DoorFillColor",
	["Freezepod Fill Color"] = "FreezepodFillColor", ["Cor de Preencher do Freezepod"] = "FreezepodFillColor",
	["Beast Outline"] = "BeastOutline", ["Contorno da Fera"] = "BeastOutline",
	["Survivor Outline"] = "SurvivorOutline", ["Contorno do Sobrevivente"] = "SurvivorOutline",
	["Computer Outline"] = "ComputerOutline", ["Contorno do Computador"] = "ComputerOutline",
	["Freezepod Outline"] = "FreezepodOutline", ["Contorno do Freezepod"] = "FreezepodOutline",
	["Door Outline"] = "DoorOutline", ["Contorno da Porta"] = "DoorOutline",
	["Charms Survivor"] = "CharmsSurvivor", ["Amuletos do Sobrevivente"] = "CharmsSurvivor",
	["Charms Beast"] = "CharmsBeast", ["Amuletos da Fera"] = "CharmsBeast",
	["Reset All Outline"] = "ResetAllOutline", ["Reset All Fill"] = "ResetAllFill",
	["Survivor"] = "Survivor", ["Sobrevivente"] = "Survivor",
	["Beast"] = "Beast", ["Fera"] = "Beast",
	["Beast Untie Player"] = "BeastUntiePlayer",
	["Anti Ragdoll"] = "AntiRagdoll",
	["Slow Beast"] = "SlowBeast", ["Slow Beast Runner"] = "SlowBeastRunner",
	["Beast Ability"] = "BeastAbility", ["Beast Power Notify"] = "BeastPowerNotify",
	["Touch Fling"] = "TouchFling", ["Macro WallHop"] = "MacroWallHop",
	["Camera Mode"] = "CameraMode", ["Noclip"] = "Noclip",
	["Auto Hit Beast"] = "AutoHitBeast", ["Auto Hit Range"] = "AutoHitRange",
	["Auto Hit Delay"] = "AutoHitDelay", ["Crawl Beast"] = "CrawlBeast",
	["Auto Tie aura"] = "AutoTieAura", ["Auto Tie After Hit"] = "AutoTieAfterHit",
	["Transparency"] = "Transparency", ["Transparência"] = "Transparency",
	["Player Spoof"] = "PlayerSpoof", ["Falsificar Jogador"] = "PlayerSpoof",
	["Hide Username"] = "HideUsername", ["Ocultar Nome"] = "HideUsername",
	["Username"] = "Username", ["Nome de Usuário"] = "Username",
	["Level"] = "Level", ["Nível"] = "Level",
	["Icon"] = "Icon", ["Ícone"] = "Icon",
	["None"] = "None", ["Nenhum"] = "None",
	["Icon: Default"] = "IconDefault", ["Ícone: Padrão"] = "IconDefault",
	["Target Nick"] = "TargetNick", ["Apelido Alvo"] = "TargetNick",
	["Nick"] = "Nick", ["Apelido"] = "Nick",
	["Camera"] = "Camera", ["Câmera"] = "Camera",
	["Enable FOV"] = "EnableFOV", ["Ativar FOV"] = "EnableFOV",
	["Field Of View"] = "FieldOfView", ["Campo de Visão"] = "FieldOfView",
	["Stretch 0.65"] = "Stretch065", ["Alongar 0.65"] = "Stretch065",
	["Stretch 0.7"] = "Stretch07", ["Alongar 0.7"] = "Stretch07",
	["Sensitivity"] = "Sensitivity", ["Sensibilidade"] = "Sensitivity",
	["Sensitivity X"] = "SensitivityX", ["Sensibilidade X"] = "SensitivityX",
	["Sensitivity Y"] = "SensitivityY", ["Sensibilidade Y"] = "SensitivityY",
	["Reset X"] = "ResetX", ["Resetar X"] = "ResetX",
	["Reset Y"] = "ResetY", ["Resetar Y"] = "ResetY",
	["Action Timers"] = "ActionTimers", ["Temporizadores de Ação"] = "ActionTimers",
	["Computer Progress"] = "ComputerProgress", ["Progresso Computador"] = "ComputerProgress",
	["Exit Door Timer"] = "ExitDoorTimer", ["Timer Porta Saída"] = "ExitDoorTimer",
	["Door Timer"] = "DoorTimer", ["Timer Porta"] = "DoorTimer",
	["Life Timer"] = "LifeTimer", ["Timer de Vida"] = "LifeTimer",
	["Walkspeed"] = "Walkspeed", ["Velocidade"] = "Walkspeed",
	["Timer Colors"] = "TimerColors", ["Cores do Timer"] = "TimerColors",
	["Computer Color"] = "ComputerColor", ["Cor Computador"] = "ComputerColor",
	["Exit Door Color"] = "ExitDoorColor", ["Cor Porta Saída"] = "ExitDoorColor",
	["Door Timer Color"] = "DoorTimerColor", ["Cor Timer Porta"] = "DoorTimerColor",
	["Life Timer Color"] = "LifeTimerColor", ["Cor Timer Vida"] = "LifeTimerColor",
	["Walkspeed Color"] = "WalkspeedColor", ["Cor Velocidade"] = "WalkspeedColor",
	["Reset Timer Colors"] = "ResetTimerColors", ["Resetar Cores Timer"] = "ResetTimerColors",
	["Beast Indicators"] = "BeastIndicators", ["Indicadores da Fera"] = "BeastIndicators",
	["GetUp Timer"] = "GetUpTimer", ["Timer Levantar"] = "GetUpTimer",
	["Beast Power"] = "BeastPower", ["Poder da Fera"] = "BeastPower",
	["Beast Power V2"] = "BeastPowerV2", ["Poder da Fera V2"] = "BeastPowerV2",
	["Beast Spawn Timer"] = "BeastSpawnTimer", ["Timer Spawn Fera"] = "BeastSpawnTimer",
	["Indicators Colors"] = "IndicatorsColors", ["Cores Indicadores"] = "IndicatorsColors",
	["GetUp Color"] = "GetUpColor", ["Cor Levantar"] = "GetUpColor",
	["Beast Power Color"] = "BeastPowerColor", ["Cor Poder Fera"] = "BeastPowerColor",
	["Beast Power V2 Color"] = "BeastPowerV2Color", ["Cor Poder Fera V2"] = "BeastPowerV2Color",
	["Beast Spawn Color"] = "BeastSpawnColor", ["Cor Spawn Fera"] = "BeastSpawnColor",
	["Reset Indicators Colors"] = "ResetIndicatorsColors", ["Resetar Cores Indicadores"] = "ResetIndicatorsColors",
	["Map Textures"] = "MapTextures", ["Texturas do Mapa"] = "MapTextures",
	["White Bricks"] = "WhiteBricks", ["Tijolos Brancos"] = "WhiteBricks",
	["Snow Map"] = "SnowMap", ["Mapa de Neve"] = "SnowMap",
	["Remove Textures"] = "RemoveTextures", ["Remover Texturas"] = "RemoveTextures",
	["Minecraft Texture"] = "MinecraftTexture", ["Textura Minecraft"] = "MinecraftTexture",
	["Double Jump Effect"] = "DoubleJumpEffect", ["Efeito Pulo Duplo"] = "DoubleJumpEffect",
	["Enter Texture ID..."] = "EnterTextureID", ["Digite o ID da Textura..."] = "EnterTextureID",
	["Apply"] = "Apply", ["Aplicar"] = "Apply",
	["FPS Setting"] = "FPSSetting", ["Config. de FPS"] = "FPSSetting",
	["FPS Boost"] = "FPSBoost", ["Boost de FPS"] = "FPSBoost",
	["Gray Character"] = "GrayCharacter", ["Personagem Cinza"] = "GrayCharacter",
	["Crosshair"] = "Crosshair", ["Mira"] = "Crosshair",
	["Button Jump"] = "ButtonJump", ["Botão de Pulo"] = "ButtonJump",
	["Padrão"] = "Default", ["Default"] = "Default",
	["Calibration"] = "Calibration", ["Calibração"] = "Calibration",
	["Enable Calibration"] = "EnableCalibration", ["Ativar Calibração"] = "EnableCalibration",
	["Brightness"] = "Brightness", ["Brilho"] = "Brightness",
	["Contrast"] = "Contrast", ["Contraste"] = "Contrast",
	["Saturation"] = "Saturation", ["Saturação"] = "Saturation",
	["Exposure"] = "Exposure", ["Exposição"] = "Exposure",
	["Temperature"] = "Temperature", ["Temperatura"] = "Temperature",
	["Blur"] = "Blur", ["Desfoque"] = "Blur",
	["Reset All"] = "ResetAll", ["Resetar Tudo"] = "ResetAll",
	["Shaders"] = "Shaders",
	["Enable Shaders"] = "EnableShaders", ["Ativar Shaders"] = "EnableShaders",
	["Preset"] = "Preset", ["Predefinição"] = "Preset",
	["Reset Shaders"] = "ResetShaders", ["Resetar Shaders"] = "ResetShaders",
	["Morning"] = "Morning", ["Manhã"] = "Morning",
	["Midday"] = "Midday", ["Meio-dia"] = "Midday",
	["Afternoon"] = "Afternoon", ["Tarde"] = "Afternoon",
	["Evening"] = "Evening", ["Entardecer"] = "Evening",
	["Night"] = "Night", ["Noite"] = "Night",
	["Midnight"] = "Midnight", ["Meia-noite"] = "Midnight",
	["Fog Settings"] = "FogSettings", ["Config. de Névoa"] = "FogSettings",
	["Black Fog"] = "BlackFog", ["Névoa Preta"] = "BlackFog",
	["Gray Fog"] = "GrayFog", ["Névoa Cinza"] = "GrayFog",
	["No Fog"] = "NoFog", ["Sem Névoa"] = "NoFog",
	["Enable Fog Mode"] = "EnableFogMode", ["Ativar Modo Névoa"] = "EnableFogMode",
	["Fog Color"] = "FogColor", ["Cor da Névoa"] = "FogColor",
	["Flashlight"] = "Flashlight", ["Lanterna"] = "Flashlight",
	["Flashlight Intensity"] = "FlashlightIntensity", ["Intensidade Lanterna"] = "FlashlightIntensity",
	["Character"] = "Character", ["Personagem"] = "Character",
	["Enable WalkSpeed"] = "EnableWalkSpeed", ["Ativar Velocidade"] = "EnableWalkSpeed",
	["Enable Fatigue"] = "EnableFatigue", ["Ativar Cansaço"] = "EnableFatigue",
	["Fatigue Delay"] = "FatigueDelay", ["Delay do Cansaço"] = "FatigueDelay",
	["Fatigue Duration"] = "FatigueDuration", ["Duração do Cansaço"] = "FatigueDuration",
	["Fatigue Speed"] = "FatigueSpeed", ["Velocidade Cansaço"] = "FatigueSpeed",
	["Enable High Jump"] = "EnableHighJump", ["Ativar Pulo Alto"] = "EnableHighJump",
	["Jump Power"] = "JumpPower", ["Força do Pulo"] = "JumpPower",
	["Enable Crawl"] = "EnableCrawl", ["Ativar Rastejar"] = "EnableCrawl",
	["Crawl Speed"] = "CrawlSpeed", ["Velocidade Rastejar"] = "CrawlSpeed",
	["Jump & Classic"] = "JumpClassic", ["Pulo & Clássico"] = "JumpClassic",
	["Enable Classic Thumbstick"] = "EnableClassicThumbstick", ["Ativar Thumbstick Clássico"] = "EnableClassicThumbstick",
	["Enable Classic Thumb..."] = "EnableClassicThumbstick",
	["Thumbstick X"] = "ThumbstickX", ["Thumbstick Y"] = "ThumbstickY",
	["Enable Jump Button"] = "EnableJumpButton", ["Ativar Botão Pulo"] = "EnableJumpButton",
	["Jump X"] = "JumpX", ["Pulo X"] = "JumpX",
	["Jump Y"] = "JumpY", ["Pulo Y"] = "JumpY",
	["Jump Scale"] = "JumpScale", ["Escala do Pulo"] = "JumpScale",
	["Auto Tie Range"] = "AutoTieRange", ["Alcance Auto Amarrar"] = "AutoTieRange",
	["Hit Aura"] = "HitAura", ["Aura de Hit"] = "HitAura",
	["Hit Aura Range"] = "HitAuraRange", ["Alcance Aura Hit"] = "HitAuraRange",
	["Enable Hitbox"] = "EnableHitbox", ["Ativar Hitbox"] = "EnableHitbox",
	["Hide Hitbox"] = "HideHitbox", ["Ocultar Hitbox"] = "HideHitbox",
	["Hitbox X"] = "HitboxX", ["Hitbox Y"] = "HitboxY", ["Hitbox Z"] = "HitboxZ",
	["Button E & Button C"] = "ButtonEButtonC", ["Botão E & Botão C"] = "ButtonEButtonC",
	["Enable E Button"] = "EnableEButton", ["Ativar Botão E"] = "EnableEButton",
	["E X"] = "EX", ["E Y"] = "EY", ["E Size"] = "ESize",
	["Tamanho E"] = "ESize",
	["Enable C Button"] = "EnableCButton", ["Ativar Botão C"] = "EnableCButton",
	["C X"] = "CX", ["C Y"] = "CY", ["C Size"] = "CSize",
	["Tamanho C"] = "CSize",
	["Volume"] = "Volume",
	["FootSteps"] = "FootSteps", ["Passos"] = "FootSteps",
	["Jump"] = "Jump", ["Pulo"] = "Jump",
	["Fall"] = "Fall", ["Queda"] = "Fall",
	["Reset Volumes"] = "ResetVolumes", ["Resetar Volumes"] = "ResetVolumes",
	["Reset Sounds"] = "ResetSounds", ["Resetar Sons"] = "ResetSounds",
	["Mute System"] = "MuteSystem", ["Silenciar Sistema"] = "MuteSystem",
	["Mute Your Footsteps"] = "MuteYourFootsteps", ["Silenciar Seus Passos"] = "MuteYourFootsteps",
	["Mute Your Jump"] = "MuteYourJump", ["Silenciar Seu Pulo"] = "MuteYourJump",
	["Mute Your Fall"] = "MuteYourFall", ["Silenciar Sua Queda"] = "MuteYourFall",
	["Mute Hit Sound"] = "MuteHitSound", ["Silenciar Som de Hit"] = "MuteHitSound",
	["Step Distance"] = "StepDistance", ["Distância de Passos"] = "StepDistance",
	["Min Distance"] = "MinDistance", ["Min Distância"] = "MinDistance",
	["Max Distance"] = "MaxDistance", ["Max Distância"] = "MaxDistance",
	["RollOff"] = "RollOff",
	["Reset Distance"] = "ResetDistance", ["Reset Distância"] = "ResetDistance",
	["Music Player"] = "MusicPlayer", ["Tocador de Música"] = "MusicPlayer",
	["Music Volume"] = "MusicVolume", ["Volume da Música"] = "MusicVolume",
	["Select"] = "Select", ["Selecionar"] = "Select",
	["Play"] = "Play", ["Tocar"] = "Play",
	["Skin Changer"] = "SkinChanger", ["Trocador de Skin"] = "SkinChanger",
	["Username..."] = "UsernamePlaceholder", ["Nome de usuário..."] = "UsernamePlaceholder",
	["Map Objects"] = "MapObjects", ["Objetos do Mapa"] = "MapObjects",
	["TP Computer"] = "TPComputer", ["TP Computador"] = "TPComputer",
	["TP Exitdoor"] = "TPExitdoor", ["TP Porta Saída"] = "TPExitdoor",
	["TP Freezepods"] = "TPFreezepods",
	["TP Crystal Cove"] = "TPCrystalCove",
	["TP Beast Cave"] = "TPBeastCave", ["TP Caverna da Fera"] = "TPBeastCave",
	["TP Map"] = "TPMap", ["TP Mapa"] = "TPMap",
	["Extras"] = "Extras",
	["Teleport to Beast"] = "TeleportToBeast", ["Teleportar p/ Fera"] = "TeleportToBeast",
	["Reset Character"] = "ResetCharacter", ["Resetar Personagem"] = "ResetCharacter",
	["Server Rejoin"] = "ServerRejoin", ["Reentrar no Servidor"] = "ServerRejoin",
	["Random Servers"] = "RandomServers", ["Servidores Aleatórios"] = "RandomServers",
	["Players Teleport"] = "PlayersTeleport", ["Teleporte de Jogadores"] = "PlayersTeleport",
	["Atualizar"] = "Update", ["Update"] = "Update",
	["Appearance"] = "Appearance", ["Aparência"] = "Appearance",
	["UI Background: Style 3"] = "UIBackground", ["Fundo da UI: Estilo 3"] = "UIBackground",
	["UI Background"] = "UIBackground", ["Fundo da UI"] = "UIBackground",
	["Custom Background ID"] = "CustomBackgroundID", ["ID de Fundo Personalizado"] = "CustomBackgroundID",
	["UI Font: Arial"] = "UIFont", ["Fonte da UI: Arial"] = "UIFont",
	["UI Font"] = "UIFont", ["Fonte da UI"] = "UIFont",
	["Shine Color"] = "ShineColor", ["Cor do Brilho"] = "ShineColor",
	["Touch Screen Interface"] = "TouchScreenInterface", ["Interface Tela Touch"] = "TouchScreenInterface",
	["Show FPS"] = "ShowFPS", ["Mostrar FPS"] = "ShowFPS",
	["Configuration"] = "Configuration", ["Configuração"] = "Configuration",
	["Show Ping"] = "ShowPing", ["Mostrar Ping"] = "ShowPing",
	["Show CPU"] = "ShowCPU", ["Mostrar CPU"] = "ShowCPU",
	["TextBox"] = "TextBoxLabel", ["Caixa de Texto"] = "TextBoxLabel",
	["FTF Eclipse V3.4 Mobile | Thank you for using FTF Eclipse."] = "ThanksFooter",
	["FTF Eclipse V3.4 Mobile | Obrigado por usar FTF Eclipse."] = "ThanksFooter",
	["Save System"] = "SaveSystem",
	["Save / Load"] = "SaveSystem",
	["Config"] = "Config",
	["Config name"] = "ConfigName", ["Nome da config"] = "ConfigName",
	["No config saved"] = "NoConfigSaved", ["Nenhuma config salva"] = "NoConfigSaved",
	["Create config"] = "CreateConfig", ["Criar config"] = "CreateConfig",
	["Load config"] = "LoadConfig", ["Carregar config"] = "LoadConfig",
	["Overwrite config"] = "OverwriteConfig", ["Sobrescrever config"] = "OverwriteConfig",
	["Delete config"] = "DeleteConfig", ["Deletar config"] = "DeleteConfig",
	["Cancel"] = "Cancel", ["Cancelar"] = "Cancel",
	["Delete"] = "Delete", ["Deletar"] = "Delete",
	["Load"] = "Load", ["Carregar"] = "Load",
	["Overwrite"] = "Overwrite", ["Sobrescrever"] = "Overwrite",
	["Announcement"] = "Announcement", ["Anúncio"] = "Announcement",
	["What's New"] = "WhatsNew", ["Novidades"] = "WhatsNew",
	["Got it"] = "GotIt", ["Entendi"] = "GotIt",
	["Close"] = "Close", ["Fechar"] = "Close",
	["Dismiss"] = "Dismiss",
	["OK"] = "OK",
	["Yes"] = "Yes", ["Sim"] = "Yes",
	["No"] = "No", ["Não"] = "No",
	["Confirm"] = "Confirm", ["Confirmar"] = "Confirm",
	["Back"] = "Back", ["Voltar"] = "Back",
	["Next"] = "Next", ["Próximo"] = "Next",
	["Done"] = "Done", ["Pronto"] = "Done",
	["Save"] = "Save", ["Salvar"] = "Save",
	["Reset"] = "Reset", ["Resetar"] = "Reset",
	["Enable"] = "Enable", ["Ativar"] = "Enable",
	["Disable"] = "Disable", ["Desativar"] = "Disable",
	["Open"] = "Open", ["Abrir"] = "Open",
	["Copy"] = "Copy", ["Copiar"] = "Copy",
	["Paste"] = "Paste", ["Colar"] = "Paste",
	["Edit"] = "Edit", ["Editar"] = "Edit",
	["Bundle Changer"] = "BundleChanger", ["Trocador de Bundle"] = "BundleChanger",
	["Accessories Changer"] = "AccessoriesChanger", ["Trocador de Acessórios"] = "AccessoriesChanger",
	["Bundle ID (Ex: 201)..."] = "BundleIDPlaceholder", ["ID do Bundle (Ex: 201)..."] = "BundleIDPlaceholder",
	["Asset/Accessory ID..."] = "AccessoryIDPlaceholder", ["ID do Asset/Acessório..."] = "AccessoryIDPlaceholder",
	["Target Player: Select..."] = "TargetPlayerSelect", ["Jogador Alvo: Selecionar..."] = "TargetPlayerSelect",
	["Target: "] = "TargetPlayer", ["Alvo: "] = "TargetPlayer",
	["Reset Skin Character"] = "ResetSkinCharacter", ["Resetar Skin do Personagem"] = "ResetSkinCharacter",
	["SKIN FOUND"] = "SkinFound", ["SKIN ENCONTRADA"] = "SkinFound",
	["Apply Skin"] = "ApplySkin", ["Aplicar Skin"] = "ApplySkin",
	["User not found"] = "UserNotFound", ["Usuário não encontrado"] = "UserNotFound",
	["Applying: "] = "Applying", ["Aplicando: "] = "Applying",
	["Applied: "] = "Applied", ["Aplicado: "] = "Applied",
	["Failed to load bundle"] = "FailedLoadBundle", ["Falha ao carregar bundle"] = "FailedLoadBundle",
	["Bundle has no outfit"] = "BundleNoOutfit", ["Bundle sem outfit"] = "BundleNoOutfit",
	["Failed to load leg"] = "FailedLoadLeg", ["Falha ao carregar perna"] = "FailedLoadLeg",
	["Leg not found"] = "LegNotFound", ["Perna não encontrada"] = "LegNotFound",
	["Removed: "] = "Removed", ["Removido: "] = "Removed",
	["Failed to load item ID: "] = "FailedLoadItem", ["Falha ao carregar item ID: "] = "FailedLoadItem",
	["Accessory Equipped!"] = "AccessoryEquipped", ["Acessório Equipado!"] = "AccessoryEquipped",
	["Tool Equipped!"] = "ToolEquipped", ["Ferramenta Equipada!"] = "ToolEquipped",
	["Enter a valid Bundle ID."] = "InvalidBundleID", ["Insira um ID de Bundle válido."] = "InvalidBundleID",
	["Enter a valid Asset ID."] = "InvalidAssetID", ["Insira um ID de Ativo válido."] = "InvalidAssetID",
	["Failed to apply skin"] = "FailedApplySkin", ["Falha ao aplicar skin"] = "FailedApplySkin",
	["No player"] = "NoPlayer", ["Nenhum player"] = "NoPlayer",
}

local function T(key)
	local tbl = Translation[currentLanguage]
	if tbl and tbl[key] then return tbl[key] end
	if Translation.EN[key] then return Translation.EN[key] end
	return key
end
getgenv().Eclipse_T = T

local function ApplyTranslation()
	local gui = PlayerGui:FindFirstChild("EclipseUI")
	if not gui then return end
	for _, obj in ipairs(gui:GetDescendants()) do
		if obj:IsA("TextLabel") or obj:IsA("TextButton") then
			if obj.Text and obj.Text ~= "" and not obj.Text:find("Config:") and not obj.Text:find("Delete \"") then
				local key = TextToKey[obj.Text]
				if key then obj.Text = T(key) end
			end
		elseif obj:IsA("TextBox") then
			local key = TextToKey[obj.PlaceholderText]
			if key then obj.PlaceholderText = T(key) end
		end
	end
	if getgenv().Eclipse_RefreshSaveSystem then pcall(getgenv().Eclipse_RefreshSaveSystem) end
end

local function SetLanguage(lang)
	if Translation[lang] then
		currentLanguage = lang
		getgenv().FTF_Language = lang
		ApplyTranslation()
	end
end

getgenv().Eclipse_SetLanguage = SetLanguage
getgenv().Eclipse_ApplyTranslation = ApplyTranslation
getgenv().Eclipse_Translation = Translation
getgenv().Eclipse_TextToKey = TextToKey

local Translatable = {}
local TranslatableElements = {}
local AllSearchable = {}

local function AddTranslatable(el, key)
	if el and key then TranslatableElements[el] = key end
end
local function AddToSearch(el, name)
	if el and name then AllSearchable[el] = name:lower() end
end

local function T(key)
	return Translation[currentLanguage][key] or key
end
_G.T = T

local PlayerNames = {}
for _, p in ipairs(Players:GetPlayers()) do
	PlayerNames[p.Name] = true
	PlayerNames[p.DisplayName] = true
end
Players.PlayerAdded:Connect(function(p)
	PlayerNames[p.Name] = true
	PlayerNames[p.DisplayName] = true
end)

local function DeveIgnorar(el, text)
	if not el or not text or text == "" then return true end
	if text == "Exit Eclipse" or text == "Sair do Eclipse" then return true end
	if text:find("Are you sure you want to close") then return true end
	if text:find("Tem certeza que quer fechar") then return true end
	if text == "Cancel" or text == "Cancelar" then return true end
	if text == "Yes, Exit" or text == "Sim, Sair" then return true end
	if text == "Close" or text == "Fechar" then return true end
	if text == "INFO" or text == "INFORMAÇÕES" then return true end
	if text == "Thank you for using Eclipse." or text == "Obrigado por usar Eclipse." then return true end
	if text:sub(1, 1) == "@" then return true end
	if PlayerNames[text] then return true end
	if text:find("^FPS:") or text:find("^Ping:") then return true end
	if text:find("^Players:") or text:find("^Max Players:") then return true end
	if text:find("^Executor:") or text:find("^Region:") or text:find("^Região:") then return true end
	return false
end

local function IsInExitOrInfo(el)
	local cur = el
	while cur do
		if cur:GetAttribute("NoTranslate") then return true end
		local n = cur.Name:lower()
		if n:find("exit") or n:find("info") then
			if n:find("exitpopup") or n:find("exitframe") or n:find("infoframe") or n:find("infopanel") or n == "info" or n == "exit" then
				return true
			end
		end
		cur = cur.Parent
		if not cur or cur:IsA("PlayerGui") then break end
	end
	return false
end

local function TryTranslate(el)
	if not el or not el.Parent then return end
	if IsInExitOrInfo(el) then return end
	if el:GetAttribute("NoTranslate") then return end
	if el:IsA("TextBox") then
		local ph = el.PlaceholderText
		if ph and ph ~= "" and not DeveIgnorar(el, ph) then
			local k = TextToKey[ph]
			if k then
				Translatable[el] = k
				el.PlaceholderText = Translation[currentLanguage][k]
			end
		end
		return
	end
	local clean = el.Text:gsub("^%s+", ""):gsub("%s+$", "")
	if DeveIgnorar(el, clean) then return end
	if Translatable[el] then
		local suffix = el:GetAttribute("TransSuffix")
		if suffix then
			el.Text = Translation[currentLanguage][Translatable[el]] .. ": " .. suffix
		else
			el.Text = Translation[currentLanguage][Translatable[el]]
		end
		return
	end
	local prefix, rest = clean:match("^(.-):%s*(.+)$")
	if prefix and TextToKey[prefix] then
		if TextToKey[clean] then
			local k2 = TextToKey[clean]
			Translatable[el] = k2
			el:SetAttribute("TransSuffix", nil)
			el.Text = Translation[currentLanguage][k2]
			return
		end
		if DeveIgnorar(el, rest) then return end
		local key = TextToKey[prefix]
		Translatable[el] = key
		el:SetAttribute("TransSuffix", rest)
		el.Text = Translation[currentLanguage][key] .. ": " .. rest
		return
	end
	local key = TextToKey[clean]
	if key then
		Translatable[el] = key
		el.Text = Translation[currentLanguage][key]
	end
end

local function TranslateAllOnce(gui)
	if not gui then return end
	for _, el in ipairs(gui:GetDescendants()) do
		if el:IsA("TextLabel") or el:IsA("TextButton") or el:IsA("TextBox") then
			TryTranslate(el)
		end
	end
end

local function UpdateLanguage()
	for el, key in pairs(Translatable) do
		if el and el.Parent then
			if el:IsA("TextBox") then
				el.PlaceholderText = Translation[currentLanguage][key] or el.PlaceholderText
			else
				local suffix = el:GetAttribute("TransSuffix")
				if suffix then
					el.Text = Translation[currentLanguage][key] .. ": " .. suffix
				else
					el.Text = Translation[currentLanguage][key] or key
				end
			end
		end
	end
	for el, key in pairs(TranslatableElements) do
		if el and el.Parent then
			el.Text = Translation[currentLanguage][key] or key
		end
	end
	if langBtn and langBtn.Parent then langBtn.Text = currentLanguage end
	if searchInput and searchInput.Parent then
		searchInput.PlaceholderText = Translation[currentLanguage].Search
	end
end
_G.UpdateLanguage = UpdateLanguage

if langBtn and not langBtn:GetAttribute("IsLangBtn") then
	langBtn:SetAttribute("IsLangBtn", true)
	langBtn.MouseButton1Click:Connect(function()
		currentLanguage = (currentLanguage == "EN") and "PT" or "EN"
		UpdateLanguage()
	end)
end

task.spawn(function()
	local gui2 = PlayerGui:WaitForChild("EclipseUI", 15)
	if not gui2 then return end
	task.wait(0.2)
	TranslateAllOnce(gui2)
	UpdateLanguage()
	gui2.DescendantAdded:Connect(function(el)
		if el:IsA("TextLabel") or el:IsA("TextButton") or el:IsA("TextBox") then
			task.wait(0.05)
			TryTranslate(el)
		end
	end)
end)

local function FilterSearch(text)
	text = text:lower()
	if text == "" then
		for element, _ in pairs(AllSearchable) do
			if element and element.Parent then element.Visible = true end
		end
		return
	end
	for element, name in pairs(AllSearchable) do
		if element and element.Parent then
			element.Visible = string.find(name, text, 1, true) ~= nil
		end
	end
end

searchInput:GetPropertyChangedSignal("Text"):Connect(function()
	FilterSearch(searchInput.Text)
end)

local function CreateGroupbox(parent, titleKey)
	local groupbox = Instance.new("Frame")
	groupbox.Size = UDim2.new(1, 0, 0, 0)
	groupbox.AutomaticSize = Enum.AutomaticSize.Y
	groupbox.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
	groupbox.BackgroundTransparency = 0.7
	groupbox.Parent = parent
	Instance.new("UICorner", groupbox).CornerRadius = UDim.new(0, 8)
	local groupboxStroke = Instance.new("UIStroke", groupbox)
	groupboxStroke.Color = Color3.fromRGB(80, 80, 80)
	groupboxStroke.Thickness = 1
	groupboxStroke.Transparency = 0.4
	local header = Instance.new("Frame", groupbox)
	header.Size = UDim2.new(1, 0, 0, 35)
	header.BackgroundTransparency = 1
	local titleLabel = Instance.new("TextLabel", header)
	titleLabel.Size = UDim2.new(1, -30, 1, 0)
	titleLabel.Position = UDim2.new(0, 22, 0, 0)
	titleLabel.BackgroundTransparency = 1
	titleLabel.Text = Translation[currentLanguage][titleKey] or titleKey
	titleLabel.Font = Enum.Font.GothamBold
	titleLabel.TextSize = 13
	titleLabel.TextColor3 = Color3.fromRGB(220, 220, 220)
	titleLabel.TextXAlignment = Enum.TextXAlignment.Left
	AddTranslatable(titleLabel, titleKey)
	local divider = Instance.new("Frame", groupbox)
	divider.Size = UDim2.new(1, -24, 0, 1)
	divider.Position = UDim2.new(0, 12, 0, 35)
	divider.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
	divider.BackgroundTransparency = 0.3
	divider.BorderSizePixel = 0
	local contentFrame = Instance.new("Frame", groupbox)
	contentFrame.Size = UDim2.new(1, -24, 0, 0)
	contentFrame.Position = UDim2.new(0, 12, 0, 45)
	contentFrame.BackgroundTransparency = 1
	contentFrame.AutomaticSize = Enum.AutomaticSize.Y
	Instance.new("UIListLayout", contentFrame).Padding = UDim.new(0, 8)
	Instance.new("UIPadding", contentFrame).PaddingBottom = UDim.new(0, 12)
	AddToSearch(groupbox, titleKey:lower())
	return groupbox, contentFrame
end

do
	Players = game:GetService("Players")
	RunService = game:GetService("RunService")
	TweenService = game:GetService("TweenService")
	Stats = game:GetService("Stats")
	getgenv().EclipseInfo = getgenv().EclipseInfo or {}
	E = getgenv().EclipseInfo
	if E.frame then E.frame:Destroy() end
	if E.conns then
		for _, v in pairs(E.conns) do
			if typeof(v) == "RBXScriptConnection" then v:Disconnect()
			elseif typeof(v) == "thread" then task.cancel(v) end
		end
	end

	local ID_CREDITS = "rbxassetid://130521044774541"
	local ID_OWNER = "rbxassetid://11322089611"
	local ID_COOWNER = "rbxassetid://13206177850"
	local ID_ADMIN = "rbxassetid://11322093465"
	local ID_TESTERS = "rbxassetid://105021642617664"
	local ID_TESTERS_LINE = "rbxassetid://81489458260315"
	local ID_SERVERINFO = "rbxassetid://15567974330"
	local ID_PLAYERINFO = "rbxassetid://13289762774"
	local ID_FPS = "rbxassetid://111974731916821"
	local ID_PING = "rbxassetid://130949219774215"
	local ID_EXECUTOR = "rbxassetid://137649072568517"
	local ID_REGION = "rbxassetid://124853612702417"
	local ID_PLAYERS = "rbxassetid://117259180607823"
	local ID_MAXPLAYERS = "rbxassetid://13289762774"

	E.frame = Instance.new("Frame")
	E.frame.Name = "InfoFrame"
	E.frame.Size = UDim2.new(0, 300, 0, 340)
	E.frame.Position = UDim2.new(0.5, 0, 0.5, 0)
	E.frame.AnchorPoint = Vector2.new(0.5, 0.5)
	E.frame.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	E.frame.BackgroundTransparency = 1
	E.frame.Visible = false
	E.frame.ZIndex = 15
	E.frame.Parent = frame
	Instance.new("UICorner", E.frame).CornerRadius = UDim.new(0, 8)
	E.stroke = Instance.new("UIStroke", E.frame)
	E.stroke.Color = Color3.fromRGB(50, 50, 50)
	E.stroke.Thickness = 1
	E.stroke.Transparency = 1
	E.title = Instance.new("TextLabel", E.frame)
	E.title.Size = UDim2.new(1, 0, 0, 35)
	E.title.BackgroundTransparency = 1
	E.title.Text = "INFO"
	E.title.Font = Enum.Font.GothamBold
	E.title.TextSize = 14
	E.title.TextColor3 = Color3.fromRGB(255, 255, 255)
	E.title.TextTransparency = 1
	AddTranslatable(E.title, "Info")
	E.scroll = Instance.new("ScrollingFrame", E.frame)
	E.scroll.Size = UDim2.new(1, -20, 1, -95)
	E.scroll.Position = UDim2.new(0, 10, 0, 40)
	E.scroll.BackgroundTransparency = 1
	E.scroll.ScrollBarThickness = 4
	E.scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	E.scroll.ScrollBarImageTransparency = 1
	Instance.new("UIListLayout", E.scroll).Padding = UDim.new(0, 12)

	local orderCount = {}
	local function ProximaOrdem(parent)
		orderCount[parent] = (orderCount[parent] or 0) + 1
		return orderCount[parent]
	end

	function MakeLabel(p, t, b, key, iconID)
		local holder = Instance.new("Frame", p)
		holder.Name = "InfoLine"
		holder.Size = UDim2.new(1, 0, 0, 18)
		holder.BackgroundTransparency = 1
		holder.LayoutOrder = ProximaOrdem(p)
		local x = 0
		if iconID then
			local ic = Instance.new("ImageLabel", holder)
			ic.Name = "IconImg"
			ic.Size = UDim2.new(0, 16, 0, 16)
			ic.Position = UDim2.new(0, 0, 0, 1)
			ic.BackgroundTransparency = 1
			ic.Image = iconID
			ic.ScaleType = Enum.ScaleType.Fit
			ic.ImageTransparency = 1
			x = 22
		end
		local l = Instance.new("TextLabel", holder)
		l.Size = UDim2.new(1, -x, 1, 0)
		l.Position = UDim2.new(0, x, 0, 0)
		l.BackgroundTransparency = 1
		l.Text = t
		l.Font = b and Enum.Font.GothamBold or Enum.Font.Gotham
		l.TextSize = 12
		l.TextColor3 = Color3.fromRGB(180, 180, 180)
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.TextTransparency = 1
		if key then AddTranslatable(l, key) end
		return l
	end

	local g = {}
	g.cb, g.cc = CreateGroupbox(E.scroll, "Credits")
	g.tb, g.tc = CreateGroupbox(E.scroll, "Testers")
	g.pb, g.pc = CreateGroupbox(E.scroll, "Player Info")
	g.sb, g.sc = CreateGroupbox(E.scroll, "Server Info")

	local starCredits = Instance.new("ImageLabel", g.cb)
	starCredits.Name = "StarCredits"
	starCredits.Size = UDim2.new(0, 18, 0, 18)
	starCredits.Position = UDim2.new(0, 8, 0, 8)
	starCredits.BackgroundTransparency = 1
	starCredits.Image = ID_CREDITS
	starCredits.ScaleType = Enum.ScaleType.Fit
	starCredits.ImageTransparency = 1
	starCredits.ZIndex = 50
	starCredits.BorderSizePixel = 0

	for _, o in pairs(g.cb:GetDescendants()) do
		if o:IsA("TextLabel") and o.Text == "Credits" then
			o.Position = UDim2.new(0, 34, o.Position.Y.Scale, o.Position.Y.Offset)
			o.Size = UDim2.new(1, -42, o.Size.Y.Scale, o.Size.Y.Offset)
			break
		end
	end

	local iconTesters = Instance.new("ImageLabel", g.tb)
	iconTesters.Name = "IconTesters"
	iconTesters.Size = UDim2.new(0, 18, 0, 18)
	iconTesters.Position = UDim2.new(0, 8, 0, 8)
	iconTesters.BackgroundTransparency = 1
	iconTesters.Image = ID_TESTERS
	iconTesters.ScaleType = Enum.ScaleType.Fit
	iconTesters.ImageTransparency = 1
	iconTesters.ZIndex = 50
	iconTesters.BorderSizePixel = 0

	for _, o in pairs(g.tb:GetDescendants()) do
		if o:IsA("TextLabel") and o.Text == "Testers" then
			o.Position = UDim2.new(0, 34, o.Position.Y.Scale, o.Position.Y.Offset)
			o.Size = UDim2.new(1, -42, o.Size.Y.Scale, o.Size.Y.Offset)
			break
		end
	end

	local iconPlayer = Instance.new("ImageLabel", g.pb)
	iconPlayer.Name = "IconPlayer"
	iconPlayer.Size = UDim2.new(0, 18, 0, 18)
	iconPlayer.Position = UDim2.new(0, 8, 0, 8)
	iconPlayer.BackgroundTransparency = 1
	iconPlayer.Image = ID_PLAYERINFO
	iconPlayer.ScaleType = Enum.ScaleType.Fit
	iconPlayer.ImageTransparency = 1
	iconPlayer.ZIndex = 50
	iconPlayer.BorderSizePixel = 0

	for _, o in pairs(g.pb:GetDescendants()) do
		if o:IsA("TextLabel") and o.Text == "Player Info" then
			o.Position = UDim2.new(0, 34, o.Position.Y.Scale, o.Position.Y.Offset)
			o.Size = UDim2.new(1, -42, o.Size.Y.Scale, o.Size.Y.Offset)
			break
		end
	end

	local iconServer = Instance.new("ImageLabel", g.sb)
	iconServer.Name = "IconServer"
	iconServer.Size = UDim2.new(0, 18, 0, 18)
	iconServer.Position = UDim2.new(0, 8, 0, 8)
	iconServer.BackgroundTransparency = 1
	iconServer.Image = ID_SERVERINFO
	iconServer.ScaleType = Enum.ScaleType.Fit
	iconServer.ImageTransparency = 1
	iconServer.ZIndex = 50
	iconServer.BorderSizePixel = 0

	for _, o in pairs(g.sb:GetDescendants()) do
		if o:IsA("TextLabel") and o.Text == "Server Info" then
			o.Position = UDim2.new(0, 34, o.Position.Y.Scale, o.Position.Y.Offset)
			o.Size = UDim2.new(1, -42, o.Size.Y.Scale, o.Size.Y.Offset)
			break
		end
	end

	MakeLabel(g.cc, "Eclipse the Creator", true)
	MakeLabel(g.cc, "Owner: @kayquet", false, nil, ID_OWNER)
	MakeLabel(g.cc, "Co-owner: @gustavo_bawnana & @x67j", false, nil, ID_COOWNER)
	MakeLabel(g.cc, "Administrator: @skztv157", false, nil, ID_ADMIN)
	MakeLabel(g.tc, "Testers: Luan, Vitor & Mz", false, nil, ID_TESTERS_LINE)
	E.fps = MakeLabel(g.pc, "FPS: 60", true, nil, ID_FPS)
	E.ping = MakeLabel(g.pc, "Ping: 0 ms", true, nil, ID_PING)
	MakeLabel(g.pc, "Executor: " .. (identifyexecutor and identifyexecutor() or "Unknown"), true, nil, ID_EXECUTOR)
	MakeLabel(g.sc, "Region: BR", true, "Region", ID_REGION)
	MakeLabel(g.sc, "Players: " .. #Players:GetPlayers(), true, nil, ID_PLAYERS)
	MakeLabel(g.sc, "Max Players: " .. Players.MaxPlayers, true, nil, ID_MAXPLAYERS)
	E.thanks = Instance.new("TextLabel", E.frame)
	E.thanks.Size = UDim2.new(1, -40, 0, 40)
	E.thanks.Position = UDim2.new(0, 20, 1, -75)
	E.thanks.BackgroundTransparency = 1
	E.thanks.Text = "Thank you for using Eclipse."
	E.thanks.Font = Enum.Font.Gotham
	E.thanks.TextSize = 11
	E.thanks.TextColor3 = Color3.fromRGB(150, 150, 150)
	E.thanks.TextTransparency = 1
	E.thanks.TextWrapped = true
	AddTranslatable(E.thanks, "Thank you for using Eclipse")
	E.closeBtn = Instance.new("TextButton", E.frame)
	E.closeBtn.Size = UDim2.new(0, 100, 0, 30)
	E.closeBtn.Position = UDim2.new(0.5, -50, 1, -40)
	E.closeBtn.Text = "Close"
	E.closeBtn.Font = Enum.Font.GothamBold
	E.closeBtn.TextSize = 13
	E.closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	E.closeBtn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	E.closeBtn.BackgroundTransparency = 1
	E.closeBtn.TextTransparency = 1
	E.closeBtn.AutoButtonColor = false
	Instance.new("UICorner", E.closeBtn).CornerRadius = UDim.new(0, 6)
	local stroke = Instance.new("UIStroke", E.closeBtn)
	stroke.Color = Color3.fromRGB(0, 0, 0)
	stroke.Thickness = 1.5
	stroke.Transparency = 0.2
	local gradClose = Instance.new("UIGradient", E.closeBtn)
	gradClose.Name = "CloseGradient"
	gradClose.Rotation = 90
	gradClose.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(60, 60, 60)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(25, 25, 25))
	})
	AddTranslatable(E.closeBtn, "Close")
	E.conns = {}
	function E.Start()
		if E.conns.hb then return end
		E.lastTime = tick()
		E.conns.hb = RunService.Heartbeat:Connect(function()
			local now = tick()
			local dt = now - E.lastTime
			E.lastTime = now
			if dt > 0 and E.frame.Visible then
				E.fps.Text = "FPS: " .. math.floor(1 / dt)
			end
		end)
		if not E.conns.ping then
			E.conns.ping = task.spawn(function()
				while E.frame and E.frame.Visible do
					pcall(function()
						local v = Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
						E.ping.Text = "Ping: " .. math.floor(v) .. " ms"
					end)
					task.wait(0.5)
				end
				E.conns.ping = nil
			end)
		end
	end
	function E.Stop()
		if E.conns.hb then E.conns.hb:Disconnect() E.conns.hb = nil end
		if E.conns.ping then task.cancel(E.conns.ping) E.conns.ping = nil end
	end
	function E.Open()
		E.Stop()
		E.frame.Visible = true
		E.Start()
		local t = TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
		TweenService:Create(E.frame, t, {BackgroundTransparency = 0}):Play()
		TweenService:Create(E.stroke, t, {Transparency = 0.2}):Play()
		TweenService:Create(E.title, t, {TextTransparency = 0}):Play()
		TweenService:Create(E.scroll, t, {ScrollBarImageTransparency = 0}):Play()
		TweenService:Create(E.closeBtn, t, {BackgroundTransparency = 0, TextTransparency = 0}):Play()
		TweenService:Create(E.thanks, t, {TextTransparency = 0}):Play()
		if starCredits then
			TweenService:Create(starCredits, t, {ImageTransparency = 0}):Play()
		end
		if iconTesters then
			TweenService:Create(iconTesters, t, {ImageTransparency = 0}):Play()
		end
		if iconPlayer then
			TweenService:Create(iconPlayer, t, {ImageTransparency = 0}):Play()
		end
		if iconServer then
			TweenService:Create(iconServer, t, {ImageTransparency = 0}):Play()
		end
		for _, o in pairs(E.scroll:GetDescendants()) do
			if o:IsA("TextLabel") then
				TweenService:Create(o, t, {TextTransparency = 0}):Play()
			elseif o:IsA("ImageLabel") and o.Name == "IconImg" then
				TweenService:Create(o, t, {ImageTransparency = 0}):Play()
			end
		end
	end
	function E.Close()
		E.Stop()
		local t = TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
		TweenService:Create(E.frame, t, {BackgroundTransparency = 1}):Play()
		TweenService:Create(E.stroke, t, {Transparency = 1}):Play()
		TweenService:Create(E.title, t, {TextTransparency = 1}):Play()
		TweenService:Create(E.scroll, t, {ScrollBarImageTransparency = 1}):Play()
		TweenService:Create(E.closeBtn, t, {BackgroundTransparency = 1, TextTransparency = 1}):Play()
		TweenService:Create(E.thanks, t, {TextTransparency = 1}):Play()
		if starCredits then
			TweenService:Create(starCredits, t, {ImageTransparency = 1}):Play()
		end
		if iconTesters then
			TweenService:Create(iconTesters, t, {ImageTransparency = 1}):Play()
		end
		if iconPlayer then
			TweenService:Create(iconPlayer, t, {ImageTransparency = 1}):Play()
		end
		if iconServer then
			TweenService:Create(iconServer, t, {ImageTransparency = 1}):Play()
		end
		for _, o in pairs(E.scroll:GetDescendants()) do
			if o:IsA("TextLabel") then
				TweenService:Create(o, t, {TextTransparency = 1}):Play()
			elseif o:IsA("ImageLabel") and o.Name == "IconImg" then
				TweenService:Create(o, t, {ImageTransparency = 1}):Play()
			end
		end
		task.wait(0.25)
		E.frame.Visible = false
	end
	infoBtn.MouseButton1Click:Connect(E.Open)
	E.closeBtn.MouseButton1Click:Connect(E.Close)
	E.closeBtn.MouseEnter:Connect(function()
		TweenService:Create(gradClose, TweenInfo.new(0.2), {Offset = Vector2.new(0, 0.1)}):Play()
	end)
	E.closeBtn.MouseLeave:Connect(function()
		TweenService:Create(gradClose, TweenInfo.new(0.2), {Offset = Vector2.new(0, 0)}):Play()
	end)
end

do
	TweenService = game:GetService("TweenService")
	local RunService = game:GetService("RunService")
	getgenv().EclipseExit = getgenv().EclipseExit or {}
	local C = getgenv().EclipseExit
	if C.frame then C.frame:Destroy() end
	if C.rgbConn then C.rgbConn:Disconnect() end

	local function GetExitTexts()
		if currentLanguage == "PT" then
			return "Sair do Eclipse", "Tem certeza que quer fechar o script? Você vai\nprecisar executar de novo para abrir novamente.", "Cancelar", "Sim, Sair"
		else
			return "Exit Eclipse", "Are you sure you want to close the script? You will\nneed to re-execute to open it again.", "Cancel", "Yes, Exit"
		end
	end

	C.frame = Instance.new("Frame")
	C.frame.Name = "ExitFrame"
	C.frame:SetAttribute("NoTranslate", true)
	C.frame.Size = UDim2.new(0, 340, 0, 170)
	C.frame.Position = UDim2.new(0.5, 0, 0.5, 0)
	C.frame.AnchorPoint = Vector2.new(0.5, 0.5)
	C.frame.BackgroundColor3 = Color3.fromRGB(10, 10, 10)
	C.frame.BackgroundTransparency = 0
	C.frame.Visible = false
	C.frame.ZIndex = 10
	C.frame.Parent = gui
	Instance.new("UICorner", C.frame).CornerRadius = UDim.new(0, 12)
	C.stroke = Instance.new("UIStroke", C.frame)
	C.stroke.Color = Color3.fromRGB(0, 0, 0)
	C.stroke.Thickness = 0
	C.stroke.Transparency = 1

	C.rgbStroke = Instance.new("UIStroke", C.frame)
	C.rgbStroke.Thickness = 3
	C.rgbStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	C.rgbStroke.Transparency = 0
	C.rgbStroke.Color = Color3.fromRGB(255, 255, 255)
	C.rgbGradient = Instance.new("UIGradient", C.rgbStroke)
	C.rgbGradient.Color = ColorSequence.new{
		ColorSequenceKeypoint.new(0, Color3.fromRGB(40, 0, 0)),
		ColorSequenceKeypoint.new(0.35, Color3.fromRGB(80, 0, 0)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 30, 30)),
		ColorSequenceKeypoint.new(0.65, Color3.fromRGB(255, 150, 150)),
		ColorSequenceKeypoint.new(0.8, Color3.fromRGB(120, 0, 0)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(40, 0, 0)),
	}
	C.rgbGradient.Rotation = 0
	C.rgbConn = RunService.Heartbeat:Connect(function(dt)
		if C.frame and C.frame.Visible then
			C.rgbGradient.Rotation = C.rgbGradient.Rotation + dt * 30
			if C.rgbGradient.Rotation >= 360 then C.rgbGradient.Rotation = 0 end
		end
	end)

	local t1, t2, t3, t4 = GetExitTexts()

	local function BordaPretaGordinha(label)
		label.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
		label.TextStrokeTransparency = 0.5
	end

	local function BordaBotao(label)
		label.TextStrokeColor3 = Color3.fromRGB(255, 255, 255)
		label.TextStrokeTransparency = 0
	end

	C.title = Instance.new("TextLabel", C.frame)
	C.title.Size = UDim2.new(1, 0, 0, 50)
	C.title.Position = UDim2.new(0, 0, 0, 10)
	C.title.BackgroundTransparency = 1
	C.title.Text = t1
	C.title.Font = Enum.Font.GothamBold
	C.title.TextSize = 19
	C.title.TextColor3 = Color3.fromRGB(255, 255, 255)
	C.title.TextTransparency = 1
	C.title.ZIndex = 11
	BordaPretaGordinha(C.title)

	C.text = Instance.new("TextLabel", C.frame)
	C.text.Size = UDim2.new(1, -40, 0, 50)
	C.text.Position = UDim2.new(0, 20, 0, 50)
	C.text.BackgroundTransparency = 1
	C.text.Text = t2
	C.text.TextWrapped = true
	C.text.Font = Enum.Font.Gotham
	C.text.TextSize = 13
	C.text.TextColor3 = Color3.fromRGB(220, 220, 220)
	C.text.TextTransparency = 1
	C.text.ZIndex = 11
	BordaPretaGordinha(C.text)

	C.cancelBtnBG = Instance.new("Frame", C.frame)
	C.cancelBtnBG.Size = UDim2.new(0, 120, 0, 38)
	C.cancelBtnBG.Position = UDim2.new(0, 35, 1, -52)
	C.cancelBtnBG.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	C.cancelBtnBG.BackgroundTransparency = 1
	C.cancelBtnBG.ZIndex = 11
	C.cancelBtnBG.BorderSizePixel = 0
	Instance.new("UICorner", C.cancelBtnBG).CornerRadius = UDim.new(0, 8)

	C.cancelBtnGradient = Instance.new("UIGradient", C.cancelBtnBG)
	C.cancelBtnGradient.Color = ColorSequence.new{
		ColorSequenceKeypoint.new(0, Color3.fromRGB(230, 230, 230)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(140, 140, 140)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(0, 0, 0)),
	}
	C.cancelBtnGradient.Rotation = 90

	C.cancelBtn = Instance.new("TextButton", C.cancelBtnBG)
	C.cancelBtn.Size = UDim2.new(1, 0, 1, 0)
	C.cancelBtn.Position = UDim2.new(0, 0, 0, 0)
	C.cancelBtn.Text = t3
	C.cancelBtn.Font = Enum.Font.GothamBold
	C.cancelBtn.TextSize = 15
	C.cancelBtn.TextColor3 = Color3.fromRGB(0, 0, 0)
	C.cancelBtn.BackgroundTransparency = 1
	C.cancelBtn.TextTransparency = 1
	C.cancelBtn.ZIndex = 12
	C.cancelBtn.AutoButtonColor = false
	BordaBotao(C.cancelBtn)
	local cancelScale = Instance.new("UIScale", C.cancelBtnBG)
	cancelScale.Scale = 1

	C.exitBtnBG = Instance.new("Frame", C.frame)
	C.exitBtnBG.Size = UDim2.new(0, 120, 0, 38)
	C.exitBtnBG.Position = UDim2.new(1, -155, 1, -52)
	C.exitBtnBG.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	C.exitBtnBG.BackgroundTransparency = 1
	C.exitBtnBG.ZIndex = 11
	C.exitBtnBG.BorderSizePixel = 0
	Instance.new("UICorner", C.exitBtnBG).CornerRadius = UDim.new(0, 8)

	C.exitBtnGradient = Instance.new("UIGradient", C.exitBtnBG)
	C.exitBtnGradient.Color = ColorSequence.new{
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 30, 30)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(120, 0, 0)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(0, 0, 0)),
	}
	C.exitBtnGradient.Rotation = 90

	C.exitBtn = Instance.new("TextButton", C.exitBtnBG)
	C.exitBtn.Size = UDim2.new(1, 0, 1, 0)
	C.exitBtn.Position = UDim2.new(0, 0, 0, 0)
	C.exitBtn.Text = t4
	C.exitBtn.Font = Enum.Font.GothamBold
	C.exitBtn.TextSize = 15
	C.exitBtn.TextColor3 = Color3.fromRGB(0, 0, 0)
	C.exitBtn.BackgroundTransparency = 1
	C.exitBtn.TextTransparency = 1
	C.exitBtn.ZIndex = 12
	C.exitBtn.AutoButtonColor = false
	BordaBotao(C.exitBtn)
	local exitScale = Instance.new("UIScale", C.exitBtnBG)
	exitScale.Scale = 1

	function C.Open()
		local a, b, c, d = GetExitTexts()
		C.title.Text = a
		C.text.Text = b
		C.cancelBtn.Text = c
		C.exitBtn.Text = d
		C.frame.Visible = true
		C.frame.Size = UDim2.new(0, 280, 0, 130)
		C.frame.BackgroundTransparency = 1
		C.rgbStroke.Transparency = 1
		C.cancelBtnBG.BackgroundTransparency = 0
		C.cancelBtn.TextTransparency = 0
		C.exitBtnBG.BackgroundTransparency = 0
		C.exitBtn.TextTransparency = 0
		local t = TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		TweenService:Create(C.frame, t, {Size = UDim2.new(0, 340, 0, 170), BackgroundTransparency = 0.05}):Play()
		TweenService:Create(C.rgbStroke, t, {Transparency = 0}):Play()
		TweenService:Create(C.stroke, t, {Transparency = 0.2}):Play()
		TweenService:Create(C.title, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {TextTransparency = 0}):Play()
		C.cancelBtnBG.Position = UDim2.new(0, 35, 1, -32)
		C.exitBtnBG.Position = UDim2.new(1, -155, 1, -32)
		TweenService:Create(C.text, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {TextTransparency = 0}):Play()
		TweenService:Create(C.cancelBtnBG, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {BackgroundTransparency = 0, Position = UDim2.new(0, 35, 1, -52)}):Play()
		TweenService:Create(C.cancelBtn, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {TextTransparency = 0}):Play()
		TweenService:Create(C.exitBtnBG, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {BackgroundTransparency = 0, Position = UDim2.new(1, -155, 1, -52)}):Play()
		TweenService:Create(C.exitBtn, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {TextTransparency = 0}):Play()
	end
	function C.Close()
		local t = TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		TweenService:Create(C.frame, t, {Size = UDim2.new(0, 300, 0, 140), BackgroundTransparency = 1}):Play()
		TweenService:Create(C.rgbStroke, t, {Transparency = 1}):Play()
		TweenService:Create(C.stroke, t, {Transparency = 1}):Play()
		TweenService:Create(C.title, t, {TextTransparency = 1}):Play()
		TweenService:Create(C.text, t, {TextTransparency = 1}):Play()
		TweenService:Create(C.cancelBtnBG, t, {BackgroundTransparency = 1}):Play()
		TweenService:Create(C.cancelBtn, t, {TextTransparency = 1}):Play()
		TweenService:Create(C.exitBtnBG, t, {BackgroundTransparency = 1}):Play()
		TweenService:Create(C.exitBtn, t, {TextTransparency = 1}):Play()
		task.wait(0.3)
		C.frame.Visible = false
	end
	closeBtn.MouseButton1Click:Connect(C.Open)
	C.cancelBtn.MouseButton1Click:Connect(C.Close)
	C.exitBtn.MouseButton1Click:Connect(function()
		TweenService:Create(exitScale, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Scale = 0.9}):Play()
		task.wait(0.15)
		C.Close()
		if getgenv().EclipseInfo and getgenv().EclipseInfo.Stop then
			getgenv().EclipseInfo.Stop()
		end
		task.wait(0.25)
		if blur then blur:Destroy() end
		if gui then gui:Destroy() end
	end)

	C.cancelBtn.MouseEnter:Connect(function()
		TweenService:Create(cancelScale, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1.08}):Play()
	end)
	C.cancelBtn.MouseLeave:Connect(function()
		TweenService:Create(cancelScale, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Scale = 1}):Play()
	end)
	C.cancelBtn.MouseButton1Down:Connect(function()
		TweenService:Create(cancelScale, TweenInfo.new(0.1), {Scale = 0.92}):Play()
	end)
	C.cancelBtn.MouseButton1Up:Connect(function()
		TweenService:Create(cancelScale, TweenInfo.new(0.3, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out), {Scale = 1}):Play()
	end)

	C.exitBtn.MouseEnter:Connect(function()
		TweenService:Create(exitScale, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1.08}):Play()
	end)
	C.exitBtn.MouseLeave:Connect(function()
		TweenService:Create(exitScale, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Scale = 1}):Play()
	end)
	C.exitBtn.MouseButton1Down:Connect(function()
		TweenService:Create(exitScale, TweenInfo.new(0.1), {Scale = 0.92}):Play()
	end)
	C.exitBtn.MouseButton1Up:Connect(function()
		TweenService:Create(exitScale, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
	end)
end

do
	UserInputService = game:GetService("UserInputService")
	local isPC = UserInputService.KeyboardEnabled
	if isPC and openButton then openButton.Visible = false end
	UserInputService.InputBegan:Connect(function(input, gp)
		if gp or not isPC then return end
		if input.KeyCode == Enum.KeyCode.K then
			frame.Visible = not frame.Visible
			if blur then blur.Size = 0 end
			if isPC and openButton then openButton.Visible = false end
		end
	end)
	miniBtn.MouseButton1Click:Connect(function()
		frame.Visible = false
		if not isPC and openButton then openButton.Visible = true end
		if blur then blur.Size = 0 end
	end)
	openButton.MouseButton1Click:Connect(function()
		if not isPC then
			frame.Visible = true
			openButton.Visible = false
			if blur then blur.Size = 0 end
		end
	end)
end

UpdateLanguage()
