--[[
============================================================
PROMPT INTERNE ? A LIRE AVANT TOUTE MODIFICATION
============================================================
Tu modifies la template GUI Ignis pour James.
Objectif : adapter / ajouter / integrer une demande SANS
casser l'existant, sans oublier de config ni de fonctionnalite.

REGLES ABSOLUES
1. Ne jamais supprimer ou renommer une fonctionnalite affichee
   sans demande explicite.
2. Garder l'API publique IgnisGUI.new(opts) et les methodes api:*.
3. Toute nouvelle option doit avoir un defaut et etre documentee.
4. Toute nouvelle valeur reglable doit passer par makeToggle /
   makeSlider / makeRangeSlider / makeDropdown / makeKeybind pour
   etre enregistree automatiquement dans la config.
5. Aucune animation de texte ni resize de police au changement d'onglet.
6. La GUI doit apparaitre complete des le premier affichage :
   gui.Enabled=false pendant la construction, puis task.defer
   charge la config et active la GUI.
7. Pas de footer. Pas de bouton Save Config. Pas de sauvegarde
   de position x/y : la GUI spawn toujours centree.
8. Logo : uniquement via LogoUrl. Aucun cache PC. logoSize=70.
   Header 80. Fond transparent, aucun contour, fallback "I" flamme.
9. Croix fermer : deux barres dessinees, pas de caractere X.
   Pas d'agrandissement au hover. Hover rouge + barres blanches.
10. Minimize : contenu visible AVANT l'agrandissement,
    window.ClipsDescendants=true, hauteur reduite = HEADER_H.
11. ACTIVE / INACTIVE : vert/rouge, coupe ESP + Boost FPS,
    ne pas changer ces couleurs.
12. ESP : 144 Hz fixe (non modifiable), tous les flags OFF par defaut, MASTER, box,
    name, health, distance, outline, skeleton, mobs, max 50 mobs.
13. Auto Execute : queue_on_teleport uniquement, aucun fichier
    autoexec, loader URL exacte, attente game:IsLoaded.
14. Auto Reconnect : PlayerRemoving + AncestryChanged + prompts
    CoreGui/GuiService, delai, suppress pendant les teleports.
15. Server Hop / Rejoin / Join Lowest : API games.roblox.com,
    exclure serveur actuel et serveurs pleins, feedback
    Working / Failed.
16. Config : IgnisHubConfig_<PlaceId>.json et IgnisHubGUI.json.
    Ne pas changer les noms de fichiers ni les cles existantes.
17. IgnisHubGUI contient : Interface Scale, Interface Transparency,
    Color Vibrance, Auto Reconnect, Auto Execute.
18. Ordre MISC : INTERFACE, AUTOMATION, PERFORMANCE, SERVER, CONFIG.
19. Demo : onglets ESP et MISC uniquement, pas AIM.
    Guard IGNIS_EMBEDDED pour ne pas lancer la demo en embed.
20. Ne pas ajouter de code specifique au killaura dans ce fichier.

CHECKLIST AVANT DE RENDRE
- luaparser : PARSE OK
- aucune fonction ni bloc duplique
- build GUI + demo sans erreur
- tous les onglets et controles presents
- config save/load OK
- Auto Execute : loader queue OK
- Auto Reconnect : teleport simule OK
- fermeture : vibrance et Boost FPS restaures
- minimize puis restore : contenu non vide
- seules les copies demandees ont ete modifiees
- pas de code mort ajoute

POINTS D'ANCRAGE
- IgnisGUI.new(opts)
- opts : active, onActiveToggle, autoReconnect, autoExecute,
  reconnectDelay, onAutoReconnect, onAutoExecute, fpsBoost,
  onFpsBoost, toggleKey, onVisibilityChanged, onToggleKeyChanged,
  guiScale, transparency, vibrance, config, configFile,
  guiConfigFile, logoUrl, logoSize, onSave, onClose
- api : section, toggle, slider, rangeSlider, dropdown, keybind,
  button, setTab, setToggleKey, toggleUI, isVisible, setScale,
  setTransparency, setVibrance, save, load, getConfig,
  setActive, isActive, destroy
- helpers : corner, pill, stroke, grad, tween, pulseButton
- IgnisGUI : ConfigPrefix, GuiConfigFile, LogoUrl, LogoFile,
  configFileFor, setAutoReconnect, queueAutoexecute,
  clearAutoexecute
- layout : W=440, H=660, HEADER_H=80, marge basse 12 px

NE PAS OUBLIER
- "la template" = modifier uniquement le fichier Desktop fourni,
  sauf demande explicite de synchronisation.
- Toute modif de layout : verifier header 80, contenu jusqu'a
  12 px du bas, minimize non vide.
- Toute modif du logo : garder lien uniquement, transparence,
  pas de contour, fallback I.
- Toute modif ESP : garder le moteur dans la demo et le guard.
- Tout nouveau toggle/slider : bon onglet, ordre, callback,
  configRecords, sauvegarde auto.
- Tout bouton serveur : re-queue Auto Execute avant teleport.
- Ne jamais casser les cles de config existantes.
============================================================
]]

-- IGNIS GUI TEMPLATE ? GUI + fonctionnalites affichees
-- Optimise : sans animation d entree, ESP 144 Hz fixe, vibrance restauree a la fermeture

local Players      = game:GetService("Players")
local UIS          = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local HttpService  = game:GetService("HttpService")
local Lighting     = game:GetService("Lighting")
local TeleportService = game:GetService("TeleportService")
local player = Players.LocalPlayer
if type(game.IsLoaded) == "function" then
    while not game:IsLoaded() do
        task.wait(0.1)
    end
end
local function corner(obj, r)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, r)
    c.Parent = obj
    return c
end
local function pill(obj)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(1, 0)
    c.Parent = obj
    return c
end
local function stroke(obj, color, thickness, transparency)
    local s = Instance.new("UIStroke")
    s.Color = color
    s.Thickness = thickness or 1
    s.Transparency = transparency or 0
    s.Parent = obj
    return s
end
local function grad(obj, c0, c1, rotation)
    local g = Instance.new("UIGradient")
    g.Color = ColorSequence.new{
        ColorSequenceKeypoint.new(0, c0),
        ColorSequenceKeypoint.new(1, c1),
    }
    g.Rotation = rotation or 90
    g.Parent = obj
    return g
end
local function tween(obj, time, props, style, dir)
    local t = TweenService:Create(obj,
        TweenInfo.new(time or 0.15, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
    t:Play()
    return t
end
local function pulseButton(btn)
    if not btn or not btn.Parent then return end
    local old = btn:FindFirstChild("IGNIS_PULSE")
    if old then old:Destroy() end
    local s = Instance.new("UIScale")
    s.Name = "IGNIS_PULSE"
    s.Scale = 1
    s.Parent = btn
    TweenService:Create(s, TweenInfo.new(0.08), { Scale = 0.92 }):Play()
    task.delay(0.08, function()
        if s.Parent then
            TweenService:Create(s, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
                { Scale = 1 }):Play()
            task.delay(0.18, function()
                if s.Parent then s:Destroy() end
            end)
        end
    end)
end
local THEME = {
    void        = Color3.fromRGB(8, 7, 6),
    panel       = Color3.fromRGB(18, 15, 13),
    panelTop    = Color3.fromRGB(34, 25, 18),
    inset       = Color3.fromRGB(11, 9, 8),
    insetTop    = Color3.fromRGB(20, 15, 11),
    surface     = Color3.fromRGB(33, 26, 20),
    surfaceTop  = Color3.fromRGB(45, 34, 25),
    surfaceDeep = Color3.fromRGB(12, 9, 7),
    neutral     = Color3.fromRGB(33, 26, 20),
    border      = Color3.fromRGB(70, 50, 34),
    borderSoft  = Color3.fromRGB(48, 36, 26),
    divider     = Color3.fromRGB(52, 39, 29),
    text        = Color3.fromRGB(245, 240, 235),
    textDim     = Color3.fromRGB(160, 150, 140),
    textFaint   = Color3.fromRGB(112, 103, 94),
    accent      = Color3.fromRGB(255, 122, 26),
    accentHi    = Color3.fromRGB(255, 176, 96),
    accentDim   = Color3.fromRGB(140, 64, 18),
    accentDeep  = Color3.fromRGB(232, 96, 12),
    accentPale  = Color3.fromRGB(255, 216, 155),
    danger      = Color3.fromRGB(235, 85, 75),
    dangerHi    = Color3.fromRGB(255, 152, 142),
    success     = Color3.fromRGB(82, 202, 112),
    ink         = Color3.fromRGB(26, 15, 7),
}
local FLAME = ColorSequence.new{
    ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255, 238, 175)),
    ColorSequenceKeypoint.new(0.26, Color3.fromRGB(255, 196, 92)),
    ColorSequenceKeypoint.new(0.58, Color3.fromRGB(255, 140, 42)),
    ColorSequenceKeypoint.new(0.82, Color3.fromRGB(240, 92, 16)),
    ColorSequenceKeypoint.new(1.00, Color3.fromRGB(190, 50, 8)),
}
local GOLD_DEEP = ColorSequence.new{
    ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255, 210, 115)),
    ColorSequenceKeypoint.new(0.34, Color3.fromRGB(255, 158, 54)),
    ColorSequenceKeypoint.new(0.70, Color3.fromRGB(232, 96, 18)),
    ColorSequenceKeypoint.new(1.00, Color3.fromRGB(176, 42, 6)),
}
local DEFAULTS = {
    SCALE         = 100, -- Interface Scale (%)
    TRANSPARENCY  = 30,  -- Interface Transparency (%)
    VIBRANCE      = 0,   -- Color Vibrance (%)
}
local IgnisGUI = {
    ConfigPrefix = "IgnisHubConfig_",
    GuiConfigFile = "IgnisHubGUI.json",
    LogoUrl = "https://cdn.discordapp.com/attachments/1507493055706562570/1581475076912578630/726950d5-478c-4de2-bcb2-1979b70d64cb.png?ex=6b1f3ef0&is=6b1ded70&hm=dbb25fd7096e4573a608c8d193dfd95e3a2115447c21cc0862445de04f20f5f6&",
    LogoFile = "ignis_logo.png",
}
function IgnisGUI.configFileFor(gameId)
    return IgnisGUI.ConfigPrefix .. tostring(tonumber(gameId) or 0) .. ".json"
end
IgnisGUI._autoExecute = false
local AUTO_EXECUTE_URL = "https://flowauth.net/v1/loaders/ede92d4491f3a525e500ba3b91099345.lua"
local AUTO_EXECUTE_CODE = [[
local genv = (getgenv and getgenv()) or _G
if genv.IGNIS_AUTOEXECUTE_RUN then return end
genv.IGNIS_AUTOEXECUTE_RUN = true
genv.IGNIS_AUTOEXECUTE_QUEUED = nil
if type(game.IsLoaded) == "function" then
    while not game:IsLoaded() do
        task.wait(0.1)
    end
end
loadstring(game:HttpGet("]] .. AUTO_EXECUTE_URL .. [["))()
]]
local function getQueueFunction()
    local genv = (type(getgenv) == "function" and getgenv()) or _G
    local candidates = {}
    local function add(fn)
        if type(fn) == "function" then candidates[#candidates + 1] = fn end
    end
    add(syn and syn.queue_on_teleport)
    add(syn and syn.queue_teleport)
    add(queue_on_teleport)
    add(queueonteleport)
    add(queueteleport)
    add(genv and genv.queue_on_teleport)
    add(genv and genv.queueonteleport)
    add(genv and genv.queueteleport)
    add(fluxus and fluxus.queue_on_teleport)
    add(fluxus and fluxus.queueonteleport)
    add(Krnl and Krnl.queue_on_teleport)
    add(Krnl and Krnl.queueonteleport)
    return candidates[1]
end
function IgnisGUI.queueAutoexecute()
    local genv = (type(getgenv) == "function" and getgenv()) or _G
    if genv.IGNIS_AUTOEXECUTE_QUEUED then return false end
    local fn = getQueueFunction()
    if not fn then
        warn("[IGNIS] Auto Execute: queue_on_teleport indisponible sur cet executeur")
        return false
    end
    local ok, err = pcall(fn, AUTO_EXECUTE_CODE)
    if not ok then
        warn("[IGNIS] Auto Execute: " .. tostring(err))
        return false
    end
    genv.IGNIS_AUTOEXECUTE_QUEUED = true
    return true
end
function IgnisGUI.clearAutoexecute()
    local genv = (type(getgenv) == "function" and getgenv()) or _G
    genv.IGNIS_AUTOEXECUTE_QUEUED = nil
    genv.IGNIS_AUTOEXECUTE_RUN = nil
    local clearers = {}
    local function add(fn)
        if type(fn) == "function" then clearers[#clearers + 1] = fn end
    end
    add(clearteleportqueue)
    add(clear_teleport_queue)
    add(clearqueueonteleport)
    add(genv and genv.clearteleportqueue)
    add(genv and genv.clear_teleport_queue)
    add(genv and genv.clearqueueonteleport)
    for _, fn in ipairs(clearers) do
        if type(fn) == "function" then
            pcall(fn)
            return true
        end
    end
    local fn = getQueueFunction()
    if fn then pcall(fn, "") end
end
local reconnectState = { on = false, armed = false, suppress = false, conns = {}, delay = 5, thread = nil }
function IgnisGUI.setAutoReconnect(on, delay)
    on = on and true or false
    reconnectState.delay = tonumber(delay) or reconnectState.delay or 5
    if on == reconnectState.on then return end
    reconnectState.on = on
    reconnectState.armed = false
    if reconnectState.thread then
        pcall(task.cancel, reconnectState.thread)
        reconnectState.thread = nil
    end
    for _, c in ipairs(reconnectState.conns) do
        pcall(function() c:Disconnect() end)
    end
    table.clear(reconnectState.conns)
    if not on then return end
    local function connect(ev, fn)
        if ev and type(ev.Connect) == "function" then
            local ok, conn = pcall(function() return ev:Connect(fn) end)
            if ok and conn then reconnectState.conns[#reconnectState.conns + 1] = conn end
        end
    end
    local function arm()
        if not reconnectState.on or reconnectState.armed or reconnectState.suppress then return end
        reconnectState.armed = true
        reconnectState.thread = task.delay(reconnectState.delay, function()
            reconnectState.thread = nil
            if not reconnectState.on then return end
            if IgnisGUI._autoExecute then pcall(IgnisGUI.queueAutoexecute) end
            local ok = pcall(function()
                if game.JobId and game.JobId ~= "" then
                    TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, player)
                else
                    TeleportService:Teleport(game.PlaceId, player)
                end
            end)
            if not ok then reconnectState.armed = false end
        end)
    end
    connect(Players.PlayerRemoving, function(plr)
        if plr == player then arm() end
    end)
    connect(player.AncestryChanged, function(_, parent)
        if not parent then arm() end
    end)
    pcall(function()
        local cg = game:GetService("CoreGui")
        local prompt = cg.RobloxPromptGui and cg.RobloxPromptGui.promptOverlay
        connect(prompt and prompt.ChildAdded, function(child)
            if child.Name == "ErrorPrompt" then arm() end
        end)
    end)
    pcall(function()
        local gs = game:GetService("GuiService")
        connect(gs:GetPropertyChangedSignal("ErrorMessage"), function()
            if gs.ErrorMessage ~= "" then arm() end
        end)
    end)
end
local function httpGet(url)
    local fn = (syn and syn.request) or (http and http.request) or http_request or request
    if type(fn) ~= "function" then return nil end
    local ok, res = pcall(fn, { Url = url, Method = "GET" })
    if not ok or type(res) ~= "table" then return nil end
    local code = res.StatusCode or res.status or res.Status
    if code and tonumber(code) ~= 200 then return nil end
    return res.Body or res.body
end
local function localAsset(path)
    if type(getcustomasset) ~= "function" then return nil end
    local ok, url = pcall(getcustomasset, path)
    if ok and type(url) == "string" and url ~= "" then return url end
    return nil
end
local function resolveLogo(url, file)
    if not url or url == "" then return nil end
    if url:match("^rbxassetid://")
        or url:match("^rbxthumb://")
        or url:match("^rbxasset://") then
        return url
    end
    if type(getcustomasset) ~= "function" or type(writefile) ~= "function" then
        return nil
    end
    local body = httpGet(url)
    if not body or body == "" then return nil end
    local hash = 5381
    for i = 1, #body do
        hash = (hash * 33 + string.byte(body, i)) % 4294967296
    end
    local base = file or "ignis_logo.png"
    local unique = base:gsub("%.png$", "") .. "_" .. tostring(hash) .. ".png"
    if not pcall(writefile, unique, body) then return nil end
    return localAsset(unique)
end
local function requestJSON(url)
    local body = nil
    local fn = (syn and syn.request) or (http and http.request) or http_request or request
    if type(fn) == "function" then
        local ok, res = pcall(fn, { Url = url, Method = "GET" })
        if ok and type(res) == "table" then
            local code = res.StatusCode or res.status or res.Status
            if not code or tonumber(code) == 200 then
                body = res.Body or res.body
            end
        end
    end
    if not body and type(game.HttpGet) == "function" then
        local ok, res = pcall(game.HttpGet, game, url)
        if ok then body = res end
    end
    if type(body) ~= "string" or body == "" then return nil end
    local ok, data = pcall(function() return HttpService:JSONDecode(body) end)
    if ok then return data end
    return nil
end
local function getPublicServers()
    local url = string.format(
        "https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100&excludeFullGames=true",
        game.PlaceId)
    local data = requestJSON(url)
    if type(data) == "table" and type(data.data) == "table" then
        return data.data
    end
    return {}
end
local function getContainer()
    local ok, hui = pcall(function()
        if typeof(gethui) == "function" then return gethui() end
    end)
    if ok and hui then return hui end
    return player:WaitForChild("PlayerGui")
end
function IgnisGUI.new(opts)
    opts = opts or {}
    local T = THEME
    local W = opts.width or 440
    local H = opts.height or 660
    local HEADER_H = 80
    local titleText = opts.title or "IGNIS HUB"
    local logoSize = math.clamp(tonumber(opts.logoSize) or 70, 16, 80)
    local logoInset = math.max(2, math.floor(logoSize * 0.08 + 0.5))
    local tabDefs = {}
    local sourceTabs = opts.tabs or {
        { name = "MAIN", subtitle = "Main settings" },
    }
    for i, d in ipairs(sourceTabs) do
        tabDefs[i] = d
    end
    local miscName = nil
    for _, d in ipairs(tabDefs) do
        if string.upper(d.name) == "MISC" then
            miscName = d.name
            break
        end
    end
    if not miscName then
        miscName = "MISC"
        tabDefs[#tabDefs + 1] = { name = "MISC", subtitle = "Interface, config & performance" }
    end
    local toggleKeyName = nil
    if opts.toggleKey ~= false then
        toggleKeyName = opts.toggleKey or "RightShift"
    end
    local cacheFile = opts.logoFile or IgnisGUI.LogoFile
    local cacheUrl = opts.logoUrl or IgnisGUI.LogoUrl
    local placeId = 0
    pcall(function() placeId = tonumber(game.PlaceId) or 0 end)
    local configFile = opts.configFile or IgnisGUI.configFileFor(placeId)
    local guiConfigFile = opts.guiConfigFile or IgnisGUI.GuiConfigFile
    local guiName = opts.guiName or "IGNIS_GUI"
    local function destroyOld(name)
        local function wipe(root)
            if not root then return end
            local old = root:FindFirstChild(name)
            if old then pcall(function() old:Destroy() end) end
        end
        wipe(getContainer())
        local pg = player:FindFirstChildOfClass("PlayerGui")
        if pg then wipe(pg) end
    end
    destroyOld(guiName)
    local gui = Instance.new("ScreenGui")
    gui.Name = guiName
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Global
    gui.DisplayOrder = opts.displayOrder or 12000
    pcall(function() gui.ClipToDeviceSafeArea = false end)
    gui.Parent = getContainer()
    gui.Enabled = false
    local viewport = (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize) or Vector2.new(1280, 720)
    if viewport.X < 200 or viewport.Y < 200 then viewport = Vector2.new(1280, 720) end
    local fit = math.min((viewport.X - 32) / W, (viewport.Y - 32) / H, 1)
    local baseScale = math.clamp(fit, 0.45, 1)
    local guiScale = math.clamp(tonumber(opts.guiScale) or DEFAULTS.SCALE, 50, 100)
    local targetScale = baseScale * (guiScale / 100)
    local initialTransparency = math.clamp(tonumber(opts.transparency) or DEFAULTS.TRANSPARENCY, 0, 100)
    local GLASS_CAP = 0.97
    local glassList, cardRows = {}, {}
    local TRANS = { PANEL = 0.50, PANEL_HOVER = 0.35, PANEL_TINT = 0.42, SWITCH = 0.05 }
    local function gl(old, mx, f)
        return math.min(GLASS_CAP, old + (mx - old) * f)
    end
    local function glassReg(obj, old, mx)
        glassList[#glassList + 1] = { obj = obj, old = old, mx = mx }
        return obj
    end
    local function setTransTable(f)
        TRANS.PANEL = gl(0.18, 0.82, f)
        TRANS.PANEL_HOVER = gl(0.12, 0.58, f)
        TRANS.PANEL_TINT = gl(0.18, 0.66, f)
    end
    setTransTable(initialTransparency / 100)
    local glassPct = initialTransparency
    local scalePct = guiScale
    local function applyGlass(pct)
        pct = math.clamp(tonumber(pct) or 30, 0, 100)
        glassPct = pct
        local f = pct / 100
        setTransTable(f)
        for i = 1, #glassList do
            local g = glassList[i]
            if g.obj and g.obj.Parent then g.obj.BackgroundTransparency = gl(g.old, g.mx, f) end
        end
        for i = 1, #cardRows do
            local row = cardRows[i]
            if row and row.Parent then
                row.BackgroundTransparency = row:GetAttribute("on") and TRANS.PANEL_TINT or TRANS.PANEL
            end
        end
    end
    local vibrance = {
        value = math.clamp(tonumber(opts.vibrance) or DEFAULTS.VIBRANCE, 0, 100),
        cce = nil,
        original = nil,
        created = false,
    }
    local function findCCE()
        for _, child in ipairs(Lighting:GetChildren()) do
            if child:IsA("ColorCorrectionEffect") then
                return child
            end
        end
        return nil
    end
    local function applyVibrance(v)
        v = math.clamp(tonumber(v) or 0, 0, 100)
        vibrance.value = v
        local cce = vibrance.cce
        if v <= 0 then
            if vibrance.created and cce then
                pcall(function() cce:Destroy() end)
                vibrance.cce = nil
                vibrance.original = nil
                vibrance.created = false
            elseif cce and vibrance.original ~= nil then
                pcall(function() cce.Saturation = vibrance.original end)
            end
            return
        end
        if not cce or not cce.Parent then
            cce = findCCE()
            if not cce then
                cce = Instance.new("ColorCorrectionEffect")
                cce.Name = "IGNIS_Vibrance"
                cce.Parent = Lighting
                vibrance.created = true
            end
            vibrance.cce = cce
            vibrance.original = cce.Saturation
        end
        pcall(function()
            cce.Saturation = math.clamp((vibrance.original or 0) + v / 30, -1, 1)
        end)
    end
    local configRecords = {}
    local configKeyUsed = {}
    local collectConfig
    local collectGuiConfig
    local isLoading = false
    local function makeConfigKey(tab, text)
        local base = tostring(tab) .. "/" .. tostring(text)
        local key = base
        local n = 2
        while configKeyUsed[key] do
            key = base .. " #" .. n
            n = n + 1
        end
        configKeyUsed[key] = true
        return key
    end
    local fpsBoost = { enabled = false, wanted = false, saved = nil }
    local function applyFpsBoost(on)
        on = on and true or false
        if on == fpsBoost.enabled then return end
        fpsBoost.enabled = on
        if on then
            local saved = { shadows = nil, quality = nil, effects = {} }
            pcall(function() saved.shadows = Lighting.GlobalShadows end)
            pcall(function() saved.quality = settings().Rendering.QualityLevel end)
            pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
            pcall(function() Lighting.GlobalShadows = false end)
            for _, child in ipairs(Lighting:GetChildren()) do
                if child:IsA("BlurEffect")
                    or child:IsA("BloomEffect")
                    or child:IsA("DepthOfFieldEffect")
                    or child:IsA("SunRaysEffect") then
                    saved.effects[child] = child.Enabled
                    pcall(function() child.Enabled = false end)
                end
            end
            fpsBoost.saved = saved
        else
            local saved = fpsBoost.saved
            fpsBoost.saved = nil
            if saved then
                if saved.quality ~= nil then
                    pcall(function() settings().Rendering.QualityLevel = saved.quality end)
                end
                if saved.shadows ~= nil then
                    pcall(function() Lighting.GlobalShadows = saved.shadows end)
                end
                for effect, wasEnabled in pairs(saved.effects) do
                    if effect and effect.Parent then
                        pcall(function() effect.Enabled = wasEnabled end)
                    end
                end
            end
        end
    end
    local function doSave()
        if type(writefile) == "function" and collectGuiConfig then
            pcall(function()
                writefile(guiConfigFile, HttpService:JSONEncode(collectGuiConfig()))
            end)
        end
        if type(opts.onSave) == "function" then
            local ok = pcall(opts.onSave)
            return ok and true or false
        end
        if type(writefile) ~= "function" then
            return false, "no_fs"
        end
        local data = (collectConfig and collectConfig()) or {}
        if type(opts.config) == "table" then
            for k, v in pairs(data) do opts.config[k] = v end
            data = opts.config
        elseif type(opts.config) == "function" then
            local ok, res = pcall(opts.config)
            if ok and type(res) == "table" then
                for k, v in pairs(data) do res[k] = v end
                data = res
            end
        end
        return pcall(function()
            writefile(configFile, HttpService:JSONEncode(data))
        end)
    end
    local saveThread = nil
    local function saveSoon()
        if isLoading then return end
        if saveThread then pcall(task.cancel, saveThread) end
        saveThread = task.delay(0.8, function()
            doSave()
            saveThread = nil
        end)
    end
    local window = Instance.new("Frame")
    window.Name = "Window"
    local topY = math.max(16, math.floor((viewport.Y - H * targetScale) * 0.5))
    window.Size = UDim2.fromOffset(W, H)
    window.Position = UDim2.fromOffset(
        math.max(16, math.floor((viewport.X - W * targetScale) * 0.5)), topY)
    window.BackgroundColor3 = Color3.fromRGB(18, 15, 13)
    window.BackgroundTransparency = 0.38
    glassReg(window, 0.02, 0.74)
    window.BorderSizePixel = 0
    window.ClipsDescendants = true
    window.Active = true
    window.ZIndex = 2
    window.Parent = gui
    corner(window, 18)
    grad(window, Color3.fromRGB(34, 25, 18), Color3.fromRGB(8, 7, 6), 90)
    local windowStroke = stroke(window, Color3.new(1, 1, 1), 1.5, 0.3)
    local windowStrokeGrad = Instance.new("UIGradient")
    windowStrokeGrad.Color = FLAME
    windowStrokeGrad.Rotation = 90
    windowStrokeGrad.Transparency = NumberSequence.new{
        NumberSequenceKeypoint.new(0.0, 0.15),
        NumberSequenceKeypoint.new(0.5, 0.75),
        NumberSequenceKeypoint.new(1.0, 0.35),
    }
    windowStrokeGrad.Parent = windowStroke
    windowStrokeGrad.Offset = Vector2.new(-0.22, 0)
    TweenService:Create(windowStrokeGrad,
        TweenInfo.new(10, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
        { Offset = Vector2.new(0.22, 0) }):Play()
    local entrance = Instance.new("UIScale")
    entrance.Scale = targetScale
    entrance.Parent = window
    collectConfig = function()
        local out = {}
        for i = 1, #configRecords do
            local rec = configRecords[i]
            local ok, value = pcall(rec.get)
            if ok then out[rec.key] = value end
        end
        out.__gui = {
            scale = scalePct,
            transparency = glassPct,
            vibrance = vibrance.value,
        }
        return out
    end
    local function setUIVisible(v)
        gui.Enabled = v and true or false
        if type(opts.onVisibilityChanged) == "function" then
            pcall(opts.onVisibilityChanged, gui.Enabled)
        end
        if not gui.Enabled then saveSoon() end
        return gui.Enabled
    end
    local activeState = opts.active ~= false
    local function syncFpsBoost()
        if activeState then
            if fpsBoost.wanted then applyFpsBoost(true) end
        else
            if fpsBoost.enabled then applyFpsBoost(false) end
        end
    end
    task.wait()
    local header = Instance.new("Frame")
    header.Name = "Header"
    header.Size = UDim2.new(1, 0, 0, HEADER_H)
    header.BackgroundColor3 = Color3.new(1, 1, 1)
    header.BackgroundTransparency = 0.45
    glassReg(header, 0.20, 0.65)
    header.BorderSizePixel = 0
    header.ZIndex = 6
    header.Parent = window
    corner(header, 16)
    grad(header, Color3.fromRGB(30, 23, 17), Color3.fromRGB(10, 8, 7), 90)
    stroke(header, T.border, 1, 0.65)
    local logoFrame = Instance.new("Frame")
    logoFrame.Name = "Logo"
    logoFrame.Size = UDim2.fromOffset(logoSize, logoSize)
    logoFrame.Position = UDim2.fromOffset(15, math.floor((HEADER_H - logoSize) * 0.5))
    logoFrame.BackgroundTransparency = 1
    logoFrame.BorderSizePixel = 0
    logoFrame.ClipsDescendants = true
    logoFrame.ZIndex = 8
    logoFrame.Parent = header
    corner(logoFrame, 11)
    local logoUrl = resolveLogo(cacheUrl, cacheFile)
    if logoUrl then
        local logoImage = Instance.new("ImageLabel")
        logoImage.BackgroundTransparency = 1
        logoImage.Position = UDim2.fromOffset(logoInset, logoInset)
        logoImage.Size = UDim2.new(1, -logoInset * 2, 1, -logoInset * 2)
        logoImage.Image = logoUrl
        logoImage.ScaleType = Enum.ScaleType.Fit
        logoImage.ResampleMode = Enum.ResamplerMode.Default
        logoImage.ZIndex = 9
        logoImage.Parent = logoFrame
    else
        local iMain = Instance.new("TextLabel")
        iMain.Size = UDim2.new(1, 0, 1, 0)
        iMain.BackgroundTransparency = 1
        iMain.Text = "I"
        iMain.TextColor3 = Color3.new(1, 1, 1)
        iMain.Font = Enum.Font.GothamBlack
        iMain.TextSize = math.max(10, math.floor(logoSize * 0.61 + 0.5))
        iMain.ZIndex = 10
        iMain.Parent = logoFrame
        local iGrad = Instance.new("UIGradient")
        iGrad.Color = FLAME
        iGrad.Parent = iMain
    end
    local title = Instance.new("TextLabel")
    local titleX = 15 + logoSize + 10
    title.Size = UDim2.new(0, math.max(80, 236 - titleX - 6), 0, 22)
    title.Position = UDim2.fromOffset(titleX, math.floor((HEADER_H - 22) * 0.5))
    title.BackgroundTransparency = 1
    title.Text = titleText
    title.TextColor3 = Color3.new(1, 1, 1)
    title.Font = Enum.Font.GothamBlack
    title.TextSize = 23
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.ZIndex = 8
    title.Parent = header
    local titleGrad = Instance.new("UIGradient")
    titleGrad.Color = FLAME
    titleGrad.Parent = title
    stroke(title, T.accentDeep, 1, 0.5)
    local ACTIVE_PAL = {
        on = {
            c0 = Color3.fromRGB(30, 40, 35), c1 = Color3.fromRGB(26, 34, 30), c2 = Color3.fromRGB(21, 28, 25),
            stroke = Color3.fromRGB(65, 190, 120), text = Color3.fromRGB(120, 235, 165),
            dot = Color3.fromRGB(90, 225, 145), halo = Color3.fromRGB(90, 225, 145),
        },
        off = {
            c0 = Color3.fromRGB(40, 31, 31), c1 = Color3.fromRGB(34, 27, 27), c2 = Color3.fromRGB(27, 21, 21),
            stroke = Color3.fromRGB(190, 85, 85), text = Color3.fromRGB(245, 135, 130),
            dot = Color3.fromRGB(235, 100, 95), halo = Color3.fromRGB(235, 100, 95),
        },
    }
    local activeBtn = Instance.new("TextButton")
    activeBtn.AnchorPoint = Vector2.new(0.5, 0.5)
    activeBtn.Size = UDim2.fromOffset(112, 28)
    activeBtn.Position = UDim2.new(1, -148, 0, HEADER_H * 0.5)
    activeBtn.BackgroundColor3 = Color3.fromRGB(35, 43, 51)
    activeBtn.BackgroundTransparency = 0.12
    activeBtn.Text = ""
    activeBtn.BorderSizePixel = 0
    activeBtn.AutoButtonColor = false
    activeBtn.Active = true
    activeBtn.ClipsDescendants = true
    activeBtn.ZIndex = 8
    activeBtn.Parent = header
    pill(activeBtn)
    local activeLabel = Instance.new("TextLabel")
    activeLabel.Size = UDim2.new(1, -34, 1, 0)
    activeLabel.Position = UDim2.new(0, 26, 0, 0)
    activeLabel.BackgroundTransparency = 1
    activeLabel.Text = "ACTIVE"
    activeLabel.Font = Enum.Font.GothamBold
    activeLabel.TextSize = 10
    activeLabel.TextXAlignment = Enum.TextXAlignment.Left
    activeLabel.TextYAlignment = Enum.TextYAlignment.Center
    activeLabel.ZIndex = 12
    activeLabel.Parent = activeBtn
    local activeGrad = Instance.new("UIGradient")
    activeGrad.Rotation = 90
    activeGrad.Parent = activeBtn
    local activeStroke = stroke(activeBtn, ACTIVE_PAL.on.stroke, 1, 0.25)
    local activeGlow = stroke(activeBtn, ACTIVE_PAL.on.halo, 1.5, 0.72)
    activeGlow.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    local activeScale = Instance.new("UIScale")
    activeScale.Scale = 1
    activeScale.Parent = activeBtn
    local activeShine = Instance.new("Frame")
    activeShine.Size = UDim2.new(1, -8, 0.46, 0)
    activeShine.Position = UDim2.fromOffset(4, 2)
    activeShine.BackgroundColor3 = Color3.new(1, 1, 1)
    activeShine.BackgroundTransparency = 0.92
    activeShine.BorderSizePixel = 0
    activeShine.ZIndex = 9
    activeShine.Parent = activeBtn
    pill(activeShine)
    local activeDot = Instance.new("Frame")
    activeDot.Size = UDim2.fromOffset(7, 7)
    activeDot.Position = UDim2.new(0, 12, 0.5, -3.5)
    activeDot.BackgroundColor3 = ACTIVE_PAL.on.dot
    activeDot.BorderSizePixel = 0
    activeDot.ZIndex = 13
    activeDot.Parent = activeBtn
    pill(activeDot)
    local dotRing = Instance.new("Frame")
    dotRing.AnchorPoint = Vector2.new(0.5, 0.5)
    dotRing.Size = UDim2.fromOffset(7, 7)
    dotRing.Position = UDim2.new(0.5, 0, 0.5, 0)
    dotRing.BackgroundTransparency = 1
    dotRing.BorderSizePixel = 0
    dotRing.ZIndex = 12
    dotRing.Parent = activeDot
    pill(dotRing)
    local dotRingStroke = stroke(dotRing, ACTIVE_PAL.on.dot, 1.5, 0.35)
    local dotPulse = Instance.new("UIScale")
    dotPulse.Scale = 0.45
    dotPulse.Parent = dotRing
    TweenService:Create(dotPulse, TweenInfo.new(2.1, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, -1),
        { Scale = 1.7 }):Play()
    TweenService:Create(dotRingStroke, TweenInfo.new(2.1, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, -1),
        { Transparency = 1 }):Play()
    local function paintActive(animate)
        local p = activeState and ACTIVE_PAL.on or ACTIVE_PAL.off
        activeLabel.Text = activeState and "ACTIVE" or "INACTIVE"
        activeGrad.Color = ColorSequence.new{
            ColorSequenceKeypoint.new(0.00, p.c0),
            ColorSequenceKeypoint.new(0.45, p.c1),
            ColorSequenceKeypoint.new(1.00, p.c2),
        }
        activeLabel.TextColor3 = p.text
        activeLabel.TextTransparency = 0
        if animate then
            tween(activeStroke, 0.2, { Color = p.stroke })
            tween(activeGlow, 0.2, { Color = p.halo })
            tween(activeDot, 0.2, { BackgroundColor3 = p.dot })
            tween(dotRingStroke, 0.2, { Color = p.dot })
        else
            activeStroke.Color = p.stroke
            activeGlow.Color = p.halo
            activeDot.BackgroundColor3 = p.dot
            dotRingStroke.Color = p.dot
        end
    end
    paintActive(false)
    local closeBtn = Instance.new("TextButton")
    closeBtn.Size = UDim2.fromOffset(30, 30)
    closeBtn.Position = UDim2.new(1, -44, 0, math.floor((HEADER_H - 30) * 0.5))
    closeBtn.BackgroundColor3 = T.surface
    closeBtn.BackgroundTransparency = 0.88
    closeBtn.Text = ""
    closeBtn.BorderSizePixel = 0
    closeBtn.AutoButtonColor = false
    closeBtn.ZIndex = 8
    closeBtn.Parent = header
    corner(closeBtn, 8)
    local closeStroke = stroke(closeBtn, T.borderSoft, 1, 0.55)
    local function makeCrossBar(rotation)
        local bar = Instance.new("Frame")
        bar.Size = UDim2.fromOffset(12, 2)
        bar.AnchorPoint = Vector2.new(0.5, 0.5)
        bar.Position = UDim2.new(0.5, 0, 0.5, 0)
        bar.Rotation = rotation
        bar.BackgroundColor3 = T.textDim
        bar.BorderSizePixel = 0
        bar.ZIndex = 9
        bar.Parent = closeBtn
        pill(bar)
        return bar
    end
    local crossA = makeCrossBar(45)
    local crossB = makeCrossBar(-45)
    closeBtn.MouseEnter:Connect(function()
        tween(closeBtn, 0.12, { BackgroundColor3 = T.danger, BackgroundTransparency = 0.08 })
        tween(closeStroke, 0.12, { Color = Color3.fromRGB(255, 152, 142), Transparency = 0.12 })
        tween(crossA, 0.12, { BackgroundColor3 = Color3.new(1, 1, 1) })
        tween(crossB, 0.12, { BackgroundColor3 = Color3.new(1, 1, 1) })
    end)
    closeBtn.MouseLeave:Connect(function()
        tween(closeBtn, 0.14, { BackgroundColor3 = T.surface, BackgroundTransparency = 0.88 })
        tween(closeStroke, 0.14, { Color = T.borderSoft, Transparency = 0.55 })
        tween(crossA, 0.14, { BackgroundColor3 = T.textDim })
        tween(crossB, 0.14, { BackgroundColor3 = T.textDim })
    end)
    local accent = Instance.new("Frame")
    accent.Size = UDim2.new(1, -28, 0, 2)
    accent.Position = UDim2.new(0, 14, 1, -1)
    accent.BackgroundColor3 = Color3.new(1, 1, 1)
    accent.BorderSizePixel = 0
    accent.ZIndex = 9
    accent.Parent = header
    pill(accent)
    local accentGrad = Instance.new("UIGradient")
    accentGrad.Color = FLAME
    accentGrad.Transparency = NumberSequence.new{
        NumberSequenceKeypoint.new(0.00, 1),
        NumberSequenceKeypoint.new(0.22, 0.18),
        NumberSequenceKeypoint.new(0.50, 0.5),
        NumberSequenceKeypoint.new(0.78, 0.18),
        NumberSequenceKeypoint.new(1.00, 1),
    }
    accentGrad.Parent = accent
    task.wait()
    local sidebar = Instance.new("Frame")
    sidebar.Size = UDim2.new(1, -24, 0, 50)
    sidebar.Position = UDim2.fromOffset(12, HEADER_H + 8)
    sidebar.BackgroundColor3 = Color3.fromRGB(22, 17, 13)
    sidebar.BackgroundTransparency = 0.55
    glassReg(sidebar, 0.15, 0.95)
    sidebar.BorderSizePixel = 0
    sidebar.ZIndex = 4
    sidebar.Parent = window
    corner(sidebar, 12)
    grad(sidebar, Color3.fromRGB(40, 28, 19), Color3.fromRGB(12, 9, 7), 90)
    stroke(sidebar, T.border, 1, 0.75)
    local contentBg = Instance.new("Frame")
    contentBg.Size = UDim2.new(1, -24, 1, -(HEADER_H + 78))
    contentBg.Position = UDim2.fromOffset(12, HEADER_H + 66)
    contentBg.BackgroundColor3 = Color3.fromRGB(11, 9, 8)
    contentBg.BackgroundTransparency = 0.60
    glassReg(contentBg, 0.2, 0.97)
    contentBg.BorderSizePixel = 0
    contentBg.ZIndex = 4
    contentBg.Parent = window
    corner(contentBg, 14)
    grad(contentBg, Color3.fromRGB(20, 15, 11), Color3.fromRGB(9, 7, 6), 90)
    stroke(contentBg, T.border, 1, 0.80)
    local content = Instance.new("Frame")
    content.Size = UDim2.new(1, -24, 1, -(HEADER_H + 78))
    content.Position = UDim2.fromOffset(12, HEADER_H + 66)
    content.BackgroundTransparency = 1
    content.ClipsDescendants = true
    content.ZIndex = 5
    content.Parent = window
    local pageTitle = Instance.new("TextLabel")
    pageTitle.Size = UDim2.new(1, -36, 0, 20)
    pageTitle.Position = UDim2.fromOffset(14, 11)
    pageTitle.BackgroundTransparency = 1
    pageTitle.Text = tabDefs[1] and tabDefs[1].name or "MAIN"
    pageTitle.TextColor3 = T.text
    pageTitle.Font = Enum.Font.GothamBold
    pageTitle.TextSize = 18
    pageTitle.TextXAlignment = Enum.TextXAlignment.Left
    pageTitle.ZIndex = 6
    pageTitle.Parent = content
    local pageSub = Instance.new("TextLabel")
    pageSub.Size = UDim2.new(1, -28, 0, 14)
    pageSub.Position = UDim2.fromOffset(14, 34)
    pageSub.BackgroundTransparency = 1
    pageSub.Text = tabDefs[1] and (tabDefs[1].subtitle or "") or ""
    pageSub.TextColor3 = T.textDim
    pageSub.Font = Enum.Font.Gotham
    pageSub.TextSize = 10
    pageSub.TextXAlignment = Enum.TextXAlignment.Left
    pageSub.ZIndex = 6
    pageSub.Parent = content
    local pageRule = Instance.new("Frame")
    pageRule.Size = UDim2.new(1, -28, 0, 1)
    pageRule.Position = UDim2.fromOffset(14, 51)
    pageRule.BackgroundColor3 = T.divider
    pageRule.BorderSizePixel = 0
    pageRule.ZIndex = 6
    pageRule.Parent = content
    local pageRuleGrad = Instance.new("UIGradient")
    pageRuleGrad.Transparency = NumberSequence.new{
        NumberSequenceKeypoint.new(0.0, 0.85),
        NumberSequenceKeypoint.new(0.5, 0.30),
        NumberSequenceKeypoint.new(1.0, 0.85),
    }
    pageRuleGrad.Parent = pageRule
    local tabs = {}
    local tabOrder = {}
    local navMeta = {}
    local currentTab = nil
    local openDropdowns = {}
    local closeAllDropdowns
    local function makeScroll(name)
        local scroll = Instance.new("ScrollingFrame")
        scroll.Name = "Scroll_" .. name
        scroll.Size = UDim2.new(1, 0, 1, -54)
        scroll.Position = UDim2.fromOffset(0, 54)
        scroll.BackgroundTransparency = 1
        scroll.BorderSizePixel = 0
        scroll.ScrollBarThickness = 2
        scroll.ScrollBarImageColor3 = T.accent
        scroll.ScrollBarImageTransparency = 0.55
        scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
        scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
        scroll.Visible = false
        scroll.ZIndex = 5
        scroll.Parent = content
        local layout = Instance.new("UIListLayout")
        layout.Padding = UDim.new(0, 6)
        layout.SortOrder = Enum.SortOrder.LayoutOrder
        layout.Parent = scroll
        local pad = Instance.new("UIPadding")
        pad.PaddingTop = UDim.new(0, 2)
        pad.PaddingBottom = UDim.new(0, 10)
        pad.PaddingLeft = UDim.new(0, 14)
        pad.PaddingRight = UDim.new(0, 14)
        pad.Parent = scroll
        tabs[name] = { scroll = scroll }
        tabOrder[name] = 0
        return scroll
    end
    for _, def in ipairs(tabDefs) do
        makeScroll(def.name)
    end
    closeAllDropdowns = function()
        for i = #openDropdowns, 1, -1 do
            local rec = openDropdowns[i]
            if rec and rec.close then pcall(rec.close) end
        end
        table.clear(openDropdowns)
    end
    local function applyScale(pct)
        pct = math.clamp(tonumber(pct) or 100, 50, 100)
        scalePct = pct
        local newScale = baseScale * (pct / 100)
        local oldScale = entrance.Scale or newScale
        if oldScale <= 0.001 then oldScale = newScale end
        local curX = window.Position.X.Offset
        local curY = window.Position.Y.Offset
        local oldW, oldH = W * oldScale, H * oldScale
        local newW, newH = W * newScale, H * newScale
        local cx = curX + oldW * 0.5
        local cy = curY + oldH * 0.5
        local nx = math.floor(cx - newW * 0.5)
        local ny = math.floor(cy - newH * 0.5)
        local vp = (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize) or viewport
        if vp.X < 100 then vp = viewport end
        nx = math.clamp(nx, 0, math.max(vp.X - newW, 0))
        ny = math.clamp(ny, 0, math.max(vp.Y - newH, 0))
        closeAllDropdowns()
        tween(entrance, 0.18, { Scale = newScale })
        tween(window, 0.18, { Position = UDim2.fromOffset(nx, ny) })
    end
    local function nextOrder(name)
        tabOrder[name] = (tabOrder[name] or 0) + 1
        return tabOrder[name]
    end
    local function resolveTab(name)
        if type(name) ~= "string" then return nil end
        local t = tabs[name]
        if not t then return nil end
        return t.scroll
    end
    local function paintNav(meta, active)
        meta.fill.BackgroundTransparency = active and 0 or 1
        meta.fillStroke.Transparency = active and 0.7 or 1
        meta.fillGlow.Transparency = active and 0.95 or 1
        meta.label.TextColor3 = active and Color3.fromRGB(26, 15, 7) or T.text
        meta.btn.BackgroundTransparency = 1
        meta.stroke.Transparency = active and 0.25 or 1
    end
    local function findTabDef(name)
        for _, d in ipairs(tabDefs) do
            if d.name == name then return d end
        end
        return nil
    end
    local function switchTab(name)
        if not tabs[name] then return end
        if currentTab == name then return end
        currentTab = name
        closeAllDropdowns()
        for n, tab in pairs(tabs) do
            local active = (n == name)
            tab.scroll.Visible = active
            if navMeta[n] then paintNav(navMeta[n], active) end
        end
        local def = findTabDef(name)
        pageTitle.Text = name
        pageSub.Text = def and (def.subtitle or "") or ""
        pageTitle.TextTransparency = 0
        pageSub.TextTransparency = 0
        local sc = tabs[name].scroll
        sc.CanvasPosition = Vector2.new(0, 0)
        sc.Position = UDim2.fromOffset(0, 54)
    end
    local navCount = #tabDefs
    local navW = 94
    if navCount > 0 then
        local maxW = math.floor(((W - 24 - 12) - 6 * (navCount - 1)) / navCount)
        navW = math.min(94, math.max(60, maxW))
    end
    for i, def in ipairs(tabDefs) do
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.fromOffset(navW, 42)
        btn.Position = UDim2.fromOffset(6 + (i - 1) * (navW + 6), 4)
        btn.BackgroundColor3 = T.panel
        btn.BackgroundTransparency = 1
        btn.Text = ""
        btn.BorderSizePixel = 0
        btn.AutoButtonColor = false
        btn.ZIndex = 6
        btn.Parent = sidebar
        corner(btn, 9)
        local btnStroke = stroke(btn, T.borderSoft, 1, 1)
        local fill = Instance.new("Frame")
        fill.Size = UDim2.new(1, 0, 1, 0)
        fill.BackgroundColor3 = Color3.new(1, 1, 1)
        fill.BackgroundTransparency = 1
        fill.BorderSizePixel = 0
        fill.ZIndex = 7
        fill.Parent = btn
        corner(fill, 9)
        local fillGrad = Instance.new("UIGradient")
        fillGrad.Color = GOLD_DEEP
        fillGrad.Rotation = 90
        fillGrad.Parent = fill
        local fillStroke = stroke(fill, T.accentHi, 1, 1)
        local fillGlow = stroke(fill, T.accent, 2, 1)
        local label = Instance.new("TextLabel")
        label.Size = UDim2.new(1, 0, 1, 0)
        label.BackgroundTransparency = 1
        label.Text = def.name
        label.TextColor3 = T.text
        label.Font = Enum.Font.GothamBold
        label.TextSize = 11
        label.ZIndex = 8
        label.Parent = btn
        navMeta[def.name] = {
            btn = btn,
            fill = fill,
            fillStroke = fillStroke,
            fillGlow = fillGlow,
            label = label,
            stroke = btnStroke,
        }
        btn.MouseEnter:Connect(function()
            if currentTab == def.name then return end
            tween(btn, 0.14, { BackgroundColor3 = T.surface, BackgroundTransparency = 0.35 })
            tween(btnStroke, 0.14, { Color = T.accent, Transparency = 0.7 })
        end)
        btn.MouseLeave:Connect(function()
            if currentTab == def.name then return end
            tween(btn, 0.16, { BackgroundTransparency = 1 })
            tween(btnStroke, 0.16, { Color = T.borderSoft, Transparency = 1 })
        end)
        btn.MouseButton1Click:Connect(function() switchTab(def.name) end)
    end
    local autoExecuteEnabled = opts.autoExecute ~= false
    IgnisGUI._autoExecute = autoExecuteEnabled
    local function teleportTo(jobId)
        if autoExecuteEnabled then pcall(IgnisGUI.queueAutoexecute) end
        reconnectState.suppress = true
        task.delay(3, function() reconnectState.suppress = false end)
        if jobId and jobId ~= "" and type(TeleportService.TeleportToPlaceInstance) == "function" then
            local ok = pcall(function()
                TeleportService:TeleportToPlaceInstance(game.PlaceId, jobId, player)
            end)
            if ok then return true end
        end
        local ok2 = pcall(function()
            TeleportService:Teleport(game.PlaceId, player)
        end)
        if not ok2 then reconnectState.suppress = false end
        return ok2
    end
    local function serverHop()
        local servers = getPublicServers()
        local candidates = {}
        for _, s in ipairs(servers) do
            local id = s.id or s.jobId
            local playing = tonumber(s.playing) or 0
            local maxPlayers = tonumber(s.maxPlayers) or 0
            if id and id ~= game.JobId and (maxPlayers == 0 or playing < maxPlayers) then
                candidates[#candidates + 1] = id
            end
        end
        if #candidates > 0 then
            return teleportTo(candidates[math.random(1, #candidates)])
        end
        return teleportTo(nil)
    end
    local function joinLowestServer()
        local servers = getPublicServers()
        local bestId, bestPlaying = nil, math.huge
        for _, s in ipairs(servers) do
            local id = s.id or s.jobId
            local playing = tonumber(s.playing) or 0
            local maxPlayers = tonumber(s.maxPlayers) or 0
            if id and id ~= game.JobId and (maxPlayers == 0 or playing < maxPlayers) then
                if playing < bestPlaying then
                    bestPlaying = playing
                    bestId = id
                end
            end
        end
        if bestId then return teleportTo(bestId) end
        return teleportTo(nil)
    end
    local function rejoinServer()
        return teleportTo(game.JobId)
    end
    local function newCard(parent, height, order, baseColor, baseTransparency)
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, 0, 0, height)
        row.BackgroundColor3 = baseColor or T.panel
        row.BackgroundTransparency = baseTransparency or TRANS.PANEL
        row.BorderSizePixel = 0
        row.LayoutOrder = order
        row.ZIndex = 6
        row.Parent = parent
        corner(row, 10)
        cardRows[#cardRows + 1] = row
        local shade = Instance.new("Frame")
        shade.Size = UDim2.new(1, 0, 1, 0)
        shade.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
        shade.BackgroundTransparency = gl(0.66, 0.97, glassPct / 100)
        glassReg(shade, 0.66, 0.97)
        shade.BorderSizePixel = 0
        shade.ZIndex = 6
        shade.Parent = row
        corner(shade, 10)
        local shadeGrad = Instance.new("UIGradient")
        shadeGrad.Color = ColorSequence.new{
            ColorSequenceKeypoint.new(0, Color3.fromRGB(70, 50, 34)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(0, 0, 0)),
        }
        shadeGrad.Rotation = 90
        shadeGrad.Parent = shade
        local cardStroke = stroke(row, T.border, 1, 0.72)
        return row, cardStroke
    end
    local function bindHover(row, cardStroke, isOn)
        local function stateOn()
            if type(isOn) == "function" then return isOn() and true or false end
            return isOn and true or false
        end
        local function on()
            tween(row, 0.14, {
                BackgroundColor3 = stateOn() and Color3.fromRGB(45, 34, 25) or T.surface,
                BackgroundTransparency = TRANS.PANEL_HOVER,
            })
            tween(cardStroke, 0.14, { Color = T.accent, Transparency = 0.52, Thickness = 1 })
        end
        local function off()
            tween(row, 0.16, {
                BackgroundColor3 = stateOn() and T.surfaceTop or T.panel,
                BackgroundTransparency = stateOn() and TRANS.PANEL_TINT or TRANS.PANEL,
            })
            tween(cardStroke, 0.18, {
                Color = stateOn() and T.accentDim or T.border,
                Transparency = stateOn() and 0.60 or 0.72, Thickness = 1,
            })
        end
        return on, off
    end
    local function makeSection(name, text)
        local scroll = resolveTab(name)
        if not scroll then return end
        local order = nextOrder(name)
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, 0, 0, 26)
        row.BackgroundTransparency = 1
        row.LayoutOrder = order
        row.ZIndex = 5
        row.Parent = scroll
        local diamond = Instance.new("Frame")
        diamond.Size = UDim2.fromOffset(4, 4)
        diamond.Position = UDim2.new(0, 8, 0.5, -2)
        diamond.Rotation = 45
        diamond.BackgroundColor3 = T.accent
        diamond.BorderSizePixel = 0
        diamond.ZIndex = 6
        diamond.Parent = row
        corner(diamond, 1)
        stroke(diamond, T.accentHi, 1, 0.8)
        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, -100, 1, 0)
        lbl.Position = UDim2.fromOffset(17, 0)
        lbl.BackgroundTransparency = 1
        lbl.Text = string.upper(text)
        lbl.TextColor3 = Color3.fromRGB(190, 160, 130)
        lbl.Font = Enum.Font.GothamBold
        lbl.TextSize = 10
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.ZIndex = 6
        lbl.Parent = row
        local line = Instance.new("Frame")
        line.Size = UDim2.new(0, 56, 0, 1)
        line.Position = UDim2.new(1, -64, 0.5, 0)
        line.BackgroundColor3 = T.accentDim
        line.BorderSizePixel = 0
        line.ZIndex = 5
        line.Parent = row
        local lineGrad = Instance.new("UIGradient")
        lineGrad.Transparency = NumberSequence.new{
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(1, 0.2),
        }
        lineGrad.Parent = line
    end
    local function makeToggle(name, text, default, callback)
        local scroll = resolveTab(name)
        if not scroll then return end
        local order = nextOrder(name)
        local st = default and true or false
        local row, cardStroke = newCard(scroll, 40, order,
            st and T.surfaceTop or T.panel, st and TRANS.PANEL_TINT or TRANS.PANEL)
        local leftBar = Instance.new("Frame")
        leftBar.Size = UDim2.new(0, 2, 0, 16)
        leftBar.Position = UDim2.new(0, 0, 0.5, -8)
        leftBar.BackgroundColor3 = Color3.new(1, 1, 1)
        leftBar.BorderSizePixel = 0
        leftBar.BackgroundTransparency = st and 0 or 1
        leftBar.ZIndex = 7
        leftBar.Parent = row
        corner(leftBar, 2)
        local barGrad = Instance.new("UIGradient")
        barGrad.Color = FLAME
        barGrad.Rotation = 90
        barGrad.Parent = leftBar
        local label = Instance.new("TextLabel")
        label.Size = UDim2.new(1, -116, 1, 0)
        label.Position = UDim2.fromOffset(14, 0)
        label.BackgroundTransparency = 1
        label.Text = text
        label.TextColor3 = T.text
        label.Font = Enum.Font.Gotham
        label.TextSize = 13
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.ZIndex = 8
        label.Parent = row
        local stateLbl = Instance.new("TextLabel")
        stateLbl.Size = UDim2.fromOffset(30, 12)
        stateLbl.Position = UDim2.new(1, -92, 0.5, -6)
        stateLbl.BackgroundTransparency = 1
        stateLbl.Text = st and "ON" or "OFF"
        stateLbl.TextColor3 = st and T.accentHi or T.text
        stateLbl.TextTransparency = st and 0 or 0.15
        stateLbl.Font = Enum.Font.GothamBold
        stateLbl.TextSize = 9
        stateLbl.TextXAlignment = Enum.TextXAlignment.Right
        stateLbl.ZIndex = 8
        stateLbl.Parent = row
        local rowHit = Instance.new("TextButton")
        rowHit.Size = UDim2.new(1, 0, 1, 0)
        rowHit.BackgroundTransparency = 1
        rowHit.Text = ""
        rowHit.AutoButtonColor = false
        rowHit.ZIndex = 8
        rowHit.Parent = row
        local switch = Instance.new("TextButton")
        switch.Size = UDim2.fromOffset(40, 20)
        switch.Position = UDim2.new(1, -52, 0.5, -10)
        switch.BackgroundColor3 = st and Color3.new(1, 1, 1) or T.surface
        switch.BackgroundTransparency = st and TRANS.SWITCH or TRANS.PANEL
        switch.Text = ""
        switch.BorderSizePixel = 0
        switch.AutoButtonColor = false
        switch.ZIndex = 9
        switch.Parent = row
        pill(switch)
        local switchGrad = Instance.new("UIGradient")
        switchGrad.Color = FLAME
        switchGrad.Rotation = 90
        switchGrad.Enabled = st
        switchGrad.Parent = switch
        local switchStroke = stroke(switch,
            st and Color3.fromRGB(255, 216, 155) or T.borderSoft, 1, st and 0.25 or 0.6)
        local switchGlow = stroke(switch, T.accent, 2, st and 0.85 or 1)
        local knob = Instance.new("Frame")
        knob.Size = UDim2.fromOffset(14, 14)
        knob.Position = st and UDim2.new(1, -17, 0.5, -7) or UDim2.new(0, 3, 0.5, -7)
        knob.BackgroundColor3 = st and T.ink or T.text
        knob.BorderSizePixel = 0
        knob.ZIndex = 10
        knob.Parent = switch
        pill(knob)
        stroke(knob, Color3.new(0, 0, 0), 1, 0.6)
        local function paint(animate)
            row:SetAttribute("on", st)
            row.BackgroundColor3 = st and T.surfaceTop or T.panel
            row.BackgroundTransparency = st and TRANS.PANEL_TINT or TRANS.PANEL
            cardStroke.Color = st and T.accentDim or T.border
            cardStroke.Transparency = st and 0.60 or 0.72
            if animate then
                tween(leftBar, 0.16, { BackgroundTransparency = st and 0 or 1 })
            else
                leftBar.BackgroundTransparency = st and 0 or 1
            end
            stateLbl.Text = st and "ON" or "OFF"
            stateLbl.TextColor3 = st and T.accentHi or T.text
            stateLbl.TextTransparency = st and 0 or 0.15
            switch.BackgroundColor3 = st and Color3.new(1, 1, 1) or T.surface
            switch.BackgroundTransparency = st and TRANS.SWITCH or TRANS.PANEL
            switchGrad.Enabled = st
            switchStroke.Color = st and Color3.fromRGB(255, 216, 155) or T.borderSoft
            switchStroke.Transparency = st and 0.25 or 0.6
            switchGlow.Transparency = st and 0.85 or 1
            knob.BackgroundColor3 = st and T.ink or T.text
            local goal = st and UDim2.new(1, -17, 0.5, -7) or UDim2.new(0, 3, 0.5, -7)
            if animate then
                tween(knob, 0.2, { Position = goal }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
            else
                knob.Position = goal
            end
        end
        paint(false)
        local function setOn(v, silent)
            st = v and true or false
            paint(true)
            if not silent and callback then pcall(callback, st) end
            if not silent then saveSoon() end
        end
        local function toggle()
            setOn(not st)
        end
        switch.MouseButton1Click:Connect(function()
            toggle()
            pulseButton(switch)
        end)
        rowHit.MouseButton1Click:Connect(toggle)
        local on, off = bindHover(row, cardStroke, function() return st end)
        rowHit.MouseEnter:Connect(on)
        rowHit.MouseLeave:Connect(off)
        switch.MouseEnter:Connect(on)
        switch.MouseLeave:Connect(off)
        configRecords[#configRecords + 1] = {
            key = makeConfigKey(name, text),
            get = function() return st end,
            set = function(v) setOn(v == true, false) end,
        }
        return {
            get = function() return st end,
            set = function(v, silent) setOn(v, silent) end,
        }
    end
    local function makeSlider(name, text, min, max, default, suffix, callback, onRelease, step)
        local scroll = resolveTab(name)
        if not scroll then return end
        local order = nextOrder(name)
        step = step or 1
        suffix = suffix or ""
        local lastVal = default
        local function formatVal(val)
            if step < 1 then return string.format("%.1f", val) .. suffix end
            return tostring(math.floor(val + 0.5)) .. suffix
        end
        local function snapValue(val)
            if step >= 1 then return math.floor(val / step + 0.5) * step end
            local inv = 1 / step
            return math.floor(val * inv + 0.5) / inv
        end
        local row, cardStroke = newCard(scroll, 56, order, T.panel, TRANS.PANEL)
        local label = Instance.new("TextLabel")
        label.Size = UDim2.new(1, -112, 0, 18)
        label.Position = UDim2.fromOffset(14, 6)
        label.BackgroundTransparency = 1
        label.Text = text
        label.TextColor3 = T.text
        label.Font = Enum.Font.Gotham
        label.TextSize = 12
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.ZIndex = 8
        label.Parent = row
        local chip = Instance.new("Frame")
        chip.Size = UDim2.fromOffset(80, 23)
        chip.Position = UDim2.new(1, -98, 0, 5.5)
        chip.BackgroundColor3 = Color3.fromRGB(33, 26, 20)
        chip.BackgroundTransparency = 0.45
        chip.BorderSizePixel = 0
        chip.ZIndex = 8
        chip.Parent = row
        corner(chip, 6)
        local chipStroke = stroke(chip, T.accentDim, 1, 0.75)
        local chipLabel = Instance.new("TextLabel")
        chipLabel.Size = UDim2.new(1, -8, 1, 0)
        chipLabel.Position = UDim2.fromOffset(4, 0)
        chipLabel.BackgroundTransparency = 1
        chipLabel.Text = formatVal(default)
        chipLabel.TextColor3 = T.accentHi
        chipLabel.Font = Enum.Font.GothamBold
        chipLabel.TextSize = 10
        chipLabel.TextXAlignment = Enum.TextXAlignment.Right
        chipLabel.TextTruncate = Enum.TextTruncate.AtEnd
        chipLabel.ZIndex = 9
        chipLabel.Parent = chip
        local track = Instance.new("Frame")
        track.Size = UDim2.new(1, -28, 0, 4)
        track.Position = UDim2.fromOffset(14, 36)
        track.BackgroundColor3 = Color3.fromRGB(11, 9, 8)
        track.BackgroundTransparency = 0.40
        track.BorderSizePixel = 0
        track.ZIndex = 7
        track.Parent = row
        pill(track)
        stroke(track, T.borderSoft, 1, 0.85)
        local rel0 = 0
        if max > min then rel0 = math.clamp((default - min) / (max - min), 0, 1) end
        local fill = Instance.new("Frame")
        fill.Size = UDim2.new(rel0, 0, 1, 0)
        fill.BackgroundColor3 = Color3.new(1, 1, 1)
        fill.BorderSizePixel = 0
        fill.ZIndex = 8
        fill.Parent = track
        pill(fill)
        local fillGrad = Instance.new("UIGradient")
        fillGrad.Color = FLAME
        fillGrad.Rotation = 180
        fillGrad.Parent = fill
        stroke(fill, T.accentHi, 1, 0.9)
        local thumb = Instance.new("Frame")
        thumb.Size = UDim2.fromOffset(2, 15)
        thumb.AnchorPoint = Vector2.new(0.5, 0.5)
        thumb.Position = UDim2.new(rel0, 0, 0.5, 0)
        thumb.BackgroundColor3 = Color3.fromRGB(255, 220, 160)
        thumb.BorderSizePixel = 0
        thumb.ZIndex = 9
        thumb.Parent = track
        pill(thumb)
        local thumbStroke = stroke(thumb, T.accent, 1, 0.55)
        local thumbScale = Instance.new("UIScale")
        thumbScale.Scale = 1
        thumbScale.Parent = thumb
        local hitbox = Instance.new("TextButton")
        hitbox.Size = UDim2.new(1, 0, 3.2, 0)
        hitbox.Position = UDim2.new(0, 0, -1.1, 0)
        hitbox.BackgroundTransparency = 1
        hitbox.Text = ""
        hitbox.AutoButtonColor = false
        hitbox.ZIndex = 10
        hitbox.Parent = track
        local function setValue(val, animate, silent)
            val = snapValue(val)
            val = math.clamp(val, min, max)
            local rel = 0
            if max > min then rel = (val - min) / (max - min) end
            if animate then
                tween(fill, 0.09, { Size = UDim2.new(rel, 0, 1, 0) })
                tween(thumb, 0.09, { Position = UDim2.new(rel, 0, 0.5, 0) })
            else
                fill.Size = UDim2.new(rel, 0, 1, 0)
                thumb.Position = UDim2.new(rel, 0, 0.5, 0)
            end
            chipLabel.Text = formatVal(val)
            lastVal = val
            if not silent then
                if callback then pcall(callback, val) end
                saveSoon()
            end
        end
        local function updateFromX(x)
            local tx = track.AbsolutePosition.X
            local tw = track.AbsoluteSize.X
            local rel = 0
            if tw > 0 then rel = math.clamp((x - tx) / tw, 0, 1) end
            setValue(min + (max - min) * rel, false)
        end
        hitbox.MouseButton1Down:Connect(function()
            tween(thumbScale, 0.1, { Scale = 1.35 })
            tween(thumbStroke, 0.1, { Transparency = 0.15, Color = T.accentHi })
            tween(chipStroke, 0.1, { Color = T.accentHi, Transparency = 0.35 })
            tween(chip, 0.1, { BackgroundColor3 = Color3.fromRGB(45, 34, 25), BackgroundTransparency = 0.30 })
            updateFromX(UIS:GetMouseLocation().X)
            local connMove, connEnd
            connMove = UIS.InputChanged:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseMovement then
                    updateFromX(input.Position.X)
                end
            end)
            connEnd = UIS.InputEnded:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1 then
                    pcall(function() connMove:Disconnect() end)
                    pcall(function() connEnd:Disconnect() end)
                    tween(thumbScale, 0.16, { Scale = 1 })
                    tween(thumbStroke, 0.16, { Transparency = 0.55, Color = T.accent })
                    tween(chipStroke, 0.14, { Color = T.accentDim, Transparency = 0.75 })
                    tween(chip, 0.14, { BackgroundColor3 = Color3.fromRGB(33, 26, 20), BackgroundTransparency = 0.45 })
                    if onRelease then pcall(onRelease, lastVal) end
                    saveSoon()
                end
            end)
        end)
        local on, off = bindHover(row, cardStroke, false)
        row.MouseEnter:Connect(on)
        row.MouseLeave:Connect(off)
        configRecords[#configRecords + 1] = {
            key = makeConfigKey(name, text),
            get = function() return lastVal end,
            set = function(v)
                if type(v) == "number" then setValue(v, false, false) end
            end,
        }
        return {
            get = function() return lastVal end,
            set = function(v, silent) setValue(v, true, silent) end,
        }
    end
    local function makeRangeSlider(name, text, min, max, defaultMin, defaultMax, suffix, callback, onRelease, step)
        local scroll = resolveTab(name)
        if not scroll then return end
        local order = nextOrder(name)
        step = step or 1
        suffix = suffix or ""
        local lo = math.clamp(tonumber(defaultMin) or min, min, max)
        local hi = math.clamp(tonumber(defaultMax) or max, min, max)
        if lo > hi then lo, hi = hi, lo end
        local function formatVal(val)
            if step < 1 then return string.format("%.1f", val) .. suffix end
            return tostring(math.floor(val + 0.5)) .. suffix
        end
        local function snapValue(val)
            if step >= 1 then return math.floor(val / step + 0.5) * step end
            local inv = 1 / step
            return math.floor(val * inv + 0.5) / inv
        end
        local row, cardStroke = newCard(scroll, 56, order, T.panel, TRANS.PANEL)
        local label = Instance.new("TextLabel")
        label.Size = UDim2.new(1, -190, 0, 18)
        label.Position = UDim2.fromOffset(14, 6)
        label.BackgroundTransparency = 1
        label.Text = text
        label.TextColor3 = T.text
        label.Font = Enum.Font.Gotham
        label.TextSize = 12
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.ZIndex = 8
        label.Parent = row
        local chip = Instance.new("Frame")
        chip.Size = UDim2.fromOffset(160, 23)
        chip.Position = UDim2.new(1, -178, 0, 5.5)
        chip.BackgroundColor3 = Color3.fromRGB(33, 26, 20)
        chip.BackgroundTransparency = 0.45
        chip.BorderSizePixel = 0
        chip.ZIndex = 8
        chip.Parent = row
        corner(chip, 6)
        local chipStroke = stroke(chip, T.accentDim, 1, 0.75)
        local chipLabel = Instance.new("TextLabel")
        chipLabel.Size = UDim2.new(1, -8, 1, 0)
        chipLabel.Position = UDim2.fromOffset(4, 0)
        chipLabel.BackgroundTransparency = 1
        chipLabel.Text = formatVal(lo) .. " - " .. formatVal(hi)
        chipLabel.TextColor3 = T.accentHi
        chipLabel.Font = Enum.Font.GothamBold
        chipLabel.TextSize = 10
        chipLabel.TextXAlignment = Enum.TextXAlignment.Center
        chipLabel.TextTruncate = Enum.TextTruncate.AtEnd
        chipLabel.ZIndex = 9
        chipLabel.Parent = chip
        local track = Instance.new("Frame")
        track.Size = UDim2.new(1, -28, 0, 4)
        track.Position = UDim2.fromOffset(14, 36)
        track.BackgroundColor3 = Color3.fromRGB(11, 9, 8)
        track.BackgroundTransparency = 0.40
        track.BorderSizePixel = 0
        track.ZIndex = 7
        track.Parent = row
        pill(track)
        stroke(track, T.borderSoft, 1, 0.85)
        local relLo, relHi = 0, 0
        if max > min then
            relLo = math.clamp((lo - min) / (max - min), 0, 1)
            relHi = math.clamp((hi - min) / (max - min), 0, 1)
        end
        local fill = Instance.new("Frame")
        fill.Position = UDim2.new(relLo, 0, 0, 0)
        fill.Size = UDim2.new(relHi - relLo, 0, 1, 0)
        fill.BackgroundColor3 = Color3.new(1, 1, 1)
        fill.BorderSizePixel = 0
        fill.ZIndex = 8
        fill.Parent = track
        pill(fill)
        local fillGrad = Instance.new("UIGradient")
        fillGrad.Color = FLAME
        fillGrad.Rotation = 180
        fillGrad.Parent = fill
        stroke(fill, T.accentHi, 1, 0.9)
        local function makeThumb(rel)
            local t = Instance.new("Frame")
            t.Size = UDim2.fromOffset(2, 15)
            t.AnchorPoint = Vector2.new(0.5, 0.5)
            t.Position = UDim2.new(rel, 0, 0.5, 0)
            t.BackgroundColor3 = Color3.fromRGB(255, 220, 160)
            t.BorderSizePixel = 0
            t.ZIndex = 9
            t.Parent = track
            pill(t)
            local s = stroke(t, T.accent, 1, 0.55)
            local sc = Instance.new("UIScale")
            sc.Scale = 1
            sc.Parent = t
            return t, s, sc
        end
        local thumbLo, thumbLoStroke, thumbLoScale = makeThumb(relLo)
        local thumbHi, thumbHiStroke, thumbHiScale = makeThumb(relHi)
        local hitbox = Instance.new("TextButton")
        hitbox.Size = UDim2.new(1, 0, 3.2, 0)
        hitbox.Position = UDim2.new(0, 0, -1.1, 0)
        hitbox.BackgroundTransparency = 1
        hitbox.Text = ""
        hitbox.AutoButtonColor = false
        hitbox.ZIndex = 10
        hitbox.Parent = track
        local lastLo, lastHi = lo, hi
        local function setValues(newLo, newHi, animate, silent)
            newLo = snapValue(newLo)
            newHi = snapValue(newHi)
            newLo = math.clamp(newLo, min, max)
            newHi = math.clamp(newHi, min, max)
            if newLo > newHi then newLo, newHi = newHi, newLo end
            lo, hi = newLo, newHi
            local rLo, rHi = 0, 0
            if max > min then
                rLo = (lo - min) / (max - min)
                rHi = (hi - min) / (max - min)
            end
            if animate then
                tween(fill, 0.09, { Position = UDim2.new(rLo, 0, 0, 0), Size = UDim2.new(rHi - rLo, 0, 1, 0) })
                tween(thumbLo, 0.09, { Position = UDim2.new(rLo, 0, 0.5, 0) })
                tween(thumbHi, 0.09, { Position = UDim2.new(rHi, 0, 0.5, 0) })
            else
                fill.Position = UDim2.new(rLo, 0, 0, 0)
                fill.Size = UDim2.new(rHi - rLo, 0, 1, 0)
                thumbLo.Position = UDim2.new(rLo, 0, 0.5, 0)
                thumbHi.Position = UDim2.new(rHi, 0, 0.5, 0)
            end
            chipLabel.Text = formatVal(lo) .. " - " .. formatVal(hi)
            lastLo, lastHi = lo, hi
            if not silent then
                if callback then pcall(callback, lo, hi) end
                saveSoon()
            end
        end
        local function updateFromX(x, which)
            local tx = track.AbsolutePosition.X
            local tw = track.AbsoluteSize.X
            local rel = 0
            if tw > 0 then rel = math.clamp((x - tx) / tw, 0, 1) end
            local v = snapValue(min + (max - min) * rel)
            v = math.clamp(v, min, max)
            if which == "lo" then
                if v > hi then v = hi end
                setValues(v, hi, false)
            else
                if v < lo then v = lo end
                setValues(lo, v, false)
            end
        end
        hitbox.MouseButton1Down:Connect(function()
            local mx = UIS:GetMouseLocation().X
            local tx = track.AbsolutePosition.X
            local tw = track.AbsoluteSize.X
            local rel = 0
            if tw > 0 then rel = math.clamp((mx - tx) / tw, 0, 1) end
            local clickedVal = min + (max - min) * rel
            local which
            if math.abs(clickedVal - lo) <= math.abs(clickedVal - hi) then
                which = "lo"
            else
                which = "hi"
            end
            updateFromX(mx, which)
            tween(thumbLoStroke, 0.1, { Color = T.accentHi, Transparency = 0.15 })
            tween(thumbHiStroke, 0.1, { Color = T.accentHi, Transparency = 0.15 })
            tween(thumbLoScale, 0.1, { Scale = 1.35 })
            tween(thumbHiScale, 0.1, { Scale = 1.35 })
            tween(chipStroke, 0.1, { Color = T.accentHi, Transparency = 0.35 })
            tween(chip, 0.1, { BackgroundColor3 = Color3.fromRGB(45, 34, 25), BackgroundTransparency = 0.30 })
            local connMove, connEnd
            connMove = UIS.InputChanged:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseMovement then
                    updateFromX(input.Position.X, which)
                end
            end)
            connEnd = UIS.InputEnded:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1 then
                    pcall(function() connMove:Disconnect() end)
                    pcall(function() connEnd:Disconnect() end)
                    tween(thumbLoStroke, 0.16, { Color = T.accent, Transparency = 0.55 })
                    tween(thumbHiStroke, 0.16, { Color = T.accent, Transparency = 0.55 })
                    tween(thumbLoScale, 0.16, { Scale = 1 })
                    tween(thumbHiScale, 0.16, { Scale = 1 })
                    tween(chipStroke, 0.14, { Color = T.accentDim, Transparency = 0.75 })
                    tween(chip, 0.14, { BackgroundColor3 = Color3.fromRGB(33, 26, 20), BackgroundTransparency = 0.45 })
                    if onRelease then pcall(onRelease, lastLo, lastHi) end
                    saveSoon()
                end
            end)
        end)
        local on, off = bindHover(row, cardStroke, false)
        row.MouseEnter:Connect(on)
        row.MouseLeave:Connect(off)
        configRecords[#configRecords + 1] = {
            key = makeConfigKey(name, text),
            get = function() return { lastLo, lastHi } end,
            set = function(v)
                if type(v) == "table" then setValues(v[1], v[2], false, false) end
            end,
        }
        return {
            get = function() return lastLo, lastHi end,
            set = function(a, b, silent) setValues(a, b, true, silent) end,
        }
    end
    local function makeDropdown(name, text, options, default, callback)
        local scroll = resolveTab(name)
        if not scroll then return end
        local order = nextOrder(name)
        local current = default
        local row, cardStroke = newCard(scroll, 46, order, T.panel, TRANS.PANEL)
        local label = Instance.new("TextLabel")
        label.Size = UDim2.new(1, -196, 1, 0)
        label.Position = UDim2.fromOffset(14, 0)
        label.BackgroundTransparency = 1
        label.Text = text
        label.TextColor3 = T.textDim
        label.Font = Enum.Font.Gotham
        label.TextSize = 12
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.ZIndex = 8
        label.Parent = row
        local valueBg = Instance.new("Frame")
        valueBg.Size = UDim2.fromOffset(142, 28)
        valueBg.Position = UDim2.new(1, -156, 0.5, -14)
        valueBg.BackgroundColor3 = T.surface
        valueBg.BackgroundTransparency = 0.55
        valueBg.BorderSizePixel = 0
        valueBg.ZIndex = 8
        valueBg.Parent = row
        corner(valueBg, 8)
        local valueStroke = stroke(valueBg, T.borderSoft, 1, 0.5)
        local valueLabel = Instance.new("TextLabel")
        valueLabel.Size = UDim2.new(1, -36, 1, 0)
        valueLabel.Position = UDim2.fromOffset(8, 0)
        valueLabel.BackgroundTransparency = 1
        valueLabel.Text = current
        valueLabel.TextColor3 = T.accentHi
        valueLabel.Font = Enum.Font.GothamBold
        valueLabel.TextSize = 11
        valueLabel.TextXAlignment = Enum.TextXAlignment.Left
        valueLabel.TextTruncate = Enum.TextTruncate.AtEnd
        valueLabel.ZIndex = 9
        valueLabel.Parent = valueBg
        local chevron = Instance.new("TextLabel")
        chevron.Size = UDim2.fromOffset(17, 17)
        chevron.Position = UDim2.new(1, -21, 0.5, -8.5)
        chevron.BackgroundTransparency = 1
        chevron.Text = "v"
        chevron.TextColor3 = T.accent
        chevron.Font = Enum.Font.GothamBold
        chevron.TextSize = 12
        chevron.ZIndex = 9
        chevron.Parent = valueBg
        local rowHit = Instance.new("TextButton")
        rowHit.Size = UDim2.new(1, 0, 1, 0)
        rowHit.BackgroundTransparency = 1
        rowHit.Text = ""
        rowHit.AutoButtonColor = false
        rowHit.ZIndex = 9
        rowHit.Parent = row
        local panel = Instance.new("Frame")
        panel.Size = UDim2.fromOffset(220, 0)
        panel.BackgroundColor3 = Color3.fromRGB(33, 26, 20)
        panel.BackgroundTransparency = gl(0.01, 0.23, glassPct / 100)
        glassReg(panel, 0.01, 0.23)
        panel.BorderSizePixel = 0
        panel.ClipsDescendants = true
        panel.Visible = false
        panel.ZIndex = 100
        panel.Parent = window
        corner(panel, 10)
        grad(panel, Color3.fromRGB(40, 28, 19), Color3.fromRGB(20, 15, 11), 90)
        stroke(panel, T.accent, 1, 0.65)
        local panelPad = Instance.new("UIPadding")
        panelPad.PaddingTop = UDim.new(0, 6)
        panelPad.PaddingBottom = UDim.new(0, 6)
        panelPad.PaddingLeft = UDim.new(0, 6)
        panelPad.PaddingRight = UDim.new(0, 6)
        panelPad.Parent = panel
        local panelList = Instance.new("UIListLayout")
        panelList.Padding = UDim.new(0, 2)
        panelList.SortOrder = Enum.SortOrder.LayoutOrder
        panelList.Parent = panel
        local rec = { closed = true }
        local optBtns = {}
        local function close()
            if rec.closed then return end
            rec.closed = true
            local w = panel.Size.X.Offset
            tween(panel, 0.13, { Size = UDim2.fromOffset(w, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
            task.delay(0.14, function()
                if rec.closed and panel.Parent then panel.Visible = false end
            end)
            chevron.Rotation = 0
            valueStroke.Color = T.borderSoft
            valueStroke.Transparency = 0.5
            cardStroke.Color = T.accentDim
            cardStroke.Transparency = 0.70
            cardStroke.Thickness = 1
            for i = #openDropdowns, 1, -1 do
                if openDropdowns[i] == rec then
                    table.remove(openDropdowns, i)
                    break
                end
            end
        end
        rec.close = close
        local function refresh()
            for opt, data in pairs(optBtns) do
                local sel = (opt == current)
                data.btn.BackgroundColor3 = sel and Color3.fromRGB(55, 36, 20) or T.panel
                data.btn.BackgroundTransparency = sel and 0.2 or 0.15
                data.label.TextColor3 = sel and T.accentHi or T.text
                data.label.Font = sel and Enum.Font.GothamBold or Enum.Font.Gotham
                data.checkIcon.Visible = sel
                data.checkBox.BackgroundColor3 = sel and Color3.fromRGB(232, 96, 18) or T.surface
                data.checkBox.BackgroundTransparency = sel and 0.1 or 0.4
                data.checkStroke.Color = sel and T.accentHi or T.borderSoft
                data.checkStroke.Transparency = sel and 0 or 0.5
            end
        end
        for i, opt in ipairs(options) do
            local optBtn = Instance.new("TextButton")
            optBtn.Size = UDim2.new(1, 0, 0, 28)
            optBtn.LayoutOrder = i
            optBtn.BackgroundColor3 = T.panel
            optBtn.BackgroundTransparency = 0.15
            optBtn.Text = ""
            optBtn.BorderSizePixel = 0
            optBtn.AutoButtonColor = false
            optBtn.ZIndex = 101
            optBtn.Parent = panel
            corner(optBtn, 8)
            local checkBox = Instance.new("Frame")
            checkBox.Size = UDim2.fromOffset(16, 16)
            checkBox.Position = UDim2.new(0, 6, 0.5, -8)
            checkBox.BackgroundColor3 = T.surface
            checkBox.BackgroundTransparency = 0.4
            checkBox.BorderSizePixel = 0
            checkBox.ZIndex = 102
            checkBox.Parent = optBtn
            corner(checkBox, 4)
            local checkStroke = stroke(checkBox, T.borderSoft, 1, 0.5)
            local checkIcon = Instance.new("TextLabel")
            checkIcon.Size = UDim2.new(1, 0, 1, 0)
            checkIcon.BackgroundTransparency = 1
            checkIcon.Text = "✓"
            checkIcon.TextColor3 = T.accentHi
            checkIcon.Font = Enum.Font.GothamBold
            checkIcon.TextSize = 12
            checkIcon.Visible = false
            checkIcon.ZIndex = 103
            checkIcon.Parent = checkBox
            local optLabel = Instance.new("TextLabel")
            optLabel.Size = UDim2.new(1, -46, 1, 0)
            optLabel.Position = UDim2.fromOffset(30, 0)
            optLabel.BackgroundTransparency = 1
            optLabel.Text = opt
            optLabel.TextColor3 = T.text
            optLabel.Font = Enum.Font.Gotham
            optLabel.TextSize = 12
            optLabel.TextXAlignment = Enum.TextXAlignment.Left
            optLabel.TextTruncate = Enum.TextTruncate.AtEnd
            optLabel.ZIndex = 102
            optLabel.Parent = optBtn
            optBtns[opt] = {
                btn = optBtn, label = optLabel,
                checkIcon = checkIcon, checkBox = checkBox, checkStroke = checkStroke,
            }
            optBtn.MouseEnter:Connect(function()
                if opt == current then return end
                tween(optBtn, 0.1, { BackgroundColor3 = T.surface, BackgroundTransparency = 0.05 })
                tween(checkBox, 0.1, { BackgroundTransparency = 0.15 })
                tween(checkStroke, 0.1, { Color = T.accent, Transparency = 0.45 })
            end)
            optBtn.MouseLeave:Connect(function()
                if opt == current then return end
                tween(optBtn, 0.1, { BackgroundColor3 = T.panel, BackgroundTransparency = 0.15 })
                tween(checkBox, 0.1, { BackgroundTransparency = 0.4 })
                tween(checkStroke, 0.1, { Color = T.borderSoft, Transparency = 0.5 })
            end)
            optBtn.MouseButton1Click:Connect(function()
                current = opt
                valueLabel.Text = opt
                refresh()
                if callback then pcall(callback, opt) end
                saveSoon()
                close()
            end)
        end
        refresh()
        local function open()
            closeAllDropdowns()
            rec.closed = false
            openDropdowns[#openDropdowns + 1] = rec
            local rp = row.AbsolutePosition
            local mp = window.AbsolutePosition
            local rs = row.AbsoluteSize
            local sc = 1
            if window.AbsoluteSize.Y > 0 then sc = window.AbsoluteSize.Y / H end
            if not sc or sc < 0.2 then sc = 1 end
            local n = #options
            local h = n * 28 + math.max(n - 1, 0) * 2 + 12
            local w = rs.X / sc
            local x = (rp.X - mp.X) / sc
            local y = (rp.Y - mp.Y) / sc + rs.Y / sc + 5
            x = math.clamp(x, 8, math.max(8, W - w - 8))
            if y + h > H - 44 then
                local alt = (rp.Y - mp.Y) / sc - h - 5
                if alt >= 76 then y = alt else y = math.max(76, H - h - 44) end
            end
            panel.Size = UDim2.fromOffset(w, 0)
            panel.Position = UDim2.fromOffset(x, y)
            panel.Visible = true
            tween(panel, 0.18, { Size = UDim2.fromOffset(w, h) }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
            tween(chevron, 0.2, { Rotation = 180 })
            tween(valueStroke, 0.14, { Color = T.accent, Transparency = 0.2 })
            tween(cardStroke, 0.14, { Color = T.accent, Transparency = 0.3, Thickness = 1.5 })
        end
        rowHit.MouseButton1Click:Connect(function()
            if rec.closed then open() else close() end
        end)
        scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
            if not rec.closed then close() end
        end)
        local on, off = bindHover(row, cardStroke, false)
        rowHit.MouseEnter:Connect(on)
        rowHit.MouseLeave:Connect(function()
            if rec.closed then off() end
        end)
        configRecords[#configRecords + 1] = {
            key = makeConfigKey(name, text),
            get = function() return current end,
            set = function(v)
                if optBtns[v] then
                    current = v
                    valueLabel.Text = v
                    refresh()
                    if callback then pcall(callback, v) end
                    saveSoon()
                end
            end,
        }
        return {
            get = function() return current end,
            set = function(v, silent)
                current = v
                valueLabel.Text = v
                refresh()
                if not silent then
                    if callback then pcall(callback, v) end
                    saveSoon()
                end
            end,
        }
    end
    local pendingBind = nil
    local bindConn = UIS.InputBegan:Connect(function(input, gp)
        if not pendingBind or gp then return end
        if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
        local keyName = input.KeyCode.Name
        pendingBind.btn.Text = keyName
        pendingBind.btn.TextColor3 = T.accentHi
        pendingBind.btn.BackgroundColor3 = T.accentDim
        if pendingBind.callback then pcall(pendingBind.callback, keyName) end
        if pendingBind.onChange then pcall(pendingBind.onChange, keyName) end
        saveSoon()
        pendingBind = nil
    end)
    local toggleConn = UIS.InputBegan:Connect(function(input, gp)
        if gp or not toggleKeyName or toggleKeyName == "" then return end
        if pendingBind then return end
        if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
        if input.KeyCode.Name ~= toggleKeyName then return end
        setUIVisible(not gui.Enabled)
    end)
    local function makeKeybind(name, text, default, callback, onChange)
        local scroll = resolveTab(name)
        if not scroll then return end
        local order = nextOrder(name)
        local row = newCard(scroll, 46, order, T.panel, TRANS.PANEL)
        local label = Instance.new("TextLabel")
        label.Size = UDim2.new(1, -150, 1, 0)
        label.Position = UDim2.fromOffset(14, 0)
        label.BackgroundTransparency = 1
        label.Text = text
        label.TextColor3 = T.text
        label.Font = Enum.Font.Gotham
        label.TextSize = 13
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.ZIndex = 8
        label.Parent = row
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.fromOffset(112, 28)
        btn.Position = UDim2.new(1, -126, 0.5, -14)
        btn.BackgroundColor3 = T.accentDim
        btn.BackgroundTransparency = 0.1
        btn.Text = default
        btn.TextColor3 = T.accentHi
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 12
        btn.BorderSizePixel = 0
        btn.AutoButtonColor = false
        btn.ZIndex = 9
        btn.Parent = row
        corner(btn, 7)
        stroke(btn, T.accent, 1, 0.5)
        btn.MouseButton1Click:Connect(function()
            pulseButton(btn)
            btn.Text = "[Press key...]"
            btn.BackgroundColor3 = T.danger
            btn.TextColor3 = Color3.fromRGB(255, 240, 235)
            pendingBind = { btn = btn, callback = callback, onChange = onChange }
        end)
        configRecords[#configRecords + 1] = {
            key = makeConfigKey(name, text),
            get = function() return btn.Text end,
            set = function(v)
                if type(v) == "string" and v ~= "" then
                    btn.Text = v
                    btn.TextColor3 = T.accentHi
                    btn.BackgroundColor3 = T.accentDim
                    if callback then pcall(callback, v) end
                    if onChange then pcall(onChange, v) end
                end
            end,
        }
        return btn
    end
    local function makeButton(name, text, buttonText, callback)
        local scroll = resolveTab(name)
        if not scroll then return end
        local order = nextOrder(name)
        local row, cardStroke = newCard(scroll, 46, order, T.panel, TRANS.PANEL)
        local label = Instance.new("TextLabel")
        label.Size = UDim2.new(1, -150, 1, 0)
        label.Position = UDim2.fromOffset(14, 0)
        label.BackgroundTransparency = 1
        label.Text = text
        label.TextColor3 = T.text
        label.Font = Enum.Font.Gotham
        label.TextSize = 13
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.ZIndex = 8
        label.Parent = row
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.fromOffset(112, 28)
        btn.Position = UDim2.new(1, -126, 0.5, -14)
        btn.BackgroundColor3 = T.accentDim
        btn.BackgroundTransparency = 0.1
        btn.Text = buttonText or "Apply"
        btn.TextColor3 = T.accentHi
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 12
        btn.BorderSizePixel = 0
        btn.AutoButtonColor = false
        btn.ZIndex = 9
        btn.Parent = row
        corner(btn, 7)
        stroke(btn, T.accent, 1, 0.5)
        btn.MouseButton1Click:Connect(function()
            pulseButton(btn)
            if callback then pcall(callback) end
        end)
        local on, off = bindHover(row, cardStroke, false)
        row.MouseEnter:Connect(on)
        row.MouseLeave:Connect(off)
        return btn
    end
    local minBtn = Instance.new("TextButton")
    minBtn.Size = UDim2.fromOffset(30, 30)
    minBtn.Position = UDim2.new(1, -84, 0, math.floor((HEADER_H - 30) * 0.5))
    minBtn.BackgroundColor3 = T.surface
    minBtn.BackgroundTransparency = 0.88
    minBtn.Text = ""
    minBtn.BorderSizePixel = 0
    minBtn.AutoButtonColor = false
    minBtn.ZIndex = 8
    minBtn.Parent = header
    corner(minBtn, 8)
    local minStroke = stroke(minBtn, T.borderSoft, 1, 0.55)
    local minBar = Instance.new("Frame")
    minBar.Size = UDim2.fromOffset(10, 2)
    minBar.Position = UDim2.new(0.5, -5, 0.5, -1)
    minBar.BackgroundColor3 = T.textDim
    minBar.BorderSizePixel = 0
    minBar.ZIndex = 9
    minBar.Parent = minBtn
    pill(minBar)
    minBtn.MouseEnter:Connect(function()
        tween(minBtn, 0.12, {
            BackgroundColor3 = Color3.fromRGB(82, 80, 78),
            BackgroundTransparency = 0.22,
        })
        tween(minStroke, 0.12, {
            Color = Color3.fromRGB(150, 146, 142),
            Transparency = 0.35,
        })
        tween(minBar, 0.12, { BackgroundColor3 = Color3.fromRGB(242, 240, 238) })
    end)
    minBtn.MouseLeave:Connect(function()
        tween(minBtn, 0.14, {
            BackgroundColor3 = T.surface,
            BackgroundTransparency = 0.88,
        })
        tween(minStroke, 0.14, {
            Color = T.borderSoft,
            Transparency = 0.55,
        })
        tween(minBar, 0.14, { BackgroundColor3 = T.textDim })
    end)
    local minimized = false
    local minSizeTween = nil
    local function setMinimized(st)
        if minimized == st then return end
        minimized = st
        closeAllDropdowns()
        minBar.Position = UDim2.new(0.5, -5, 0.5, -1)
        if minSizeTween then pcall(function() minSizeTween:Cancel() end) end
        if st then
            minSizeTween = tween(window, 0.2, { Size = UDim2.fromOffset(W, HEADER_H) },
                Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
            task.delay(0.21, function()
                if not minimized then return end
                sidebar.Visible = false
                contentBg.Visible = false
                content.Visible = false
            end)
        else
            sidebar.Visible = true
            contentBg.Visible = true
            content.Visible = true
            minSizeTween = tween(window, 0.2, { Size = UDim2.fromOffset(W, H) },
                Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
        end
    end
    minBtn.Activated:Connect(function()
        pulseButton(minBtn)
        setMinimized(not minimized)
    end)
    header.Active = true
    local dragging, dragStart, startPos, dragConn = false, nil, nil, nil
    header.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = window.Position
            if dragConn then pcall(function() dragConn:Disconnect() end) end
            dragConn = UIS.InputChanged:Connect(function(moveInput)
                if not dragging or not dragStart then return end
                if moveInput.UserInputType ~= Enum.UserInputType.MouseMovement
                    and moveInput.UserInputType ~= Enum.UserInputType.Touch then return end
                local dx = moveInput.Position.X - dragStart.X
                local dy = moveInput.Position.Y - dragStart.Y
                local nx = startPos.X.Offset + dx
                local ny = startPos.Y.Offset + dy
                local vp = (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize) or viewport
                nx = math.clamp(nx, -(W - 90), math.max(vp.X - 90, 0))
                ny = math.clamp(ny, 0, math.max(vp.Y - 50, 0))
                window.Position = UDim2.fromOffset(nx, ny)
            end)
            local conn
            conn = input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                    if dragConn then pcall(function() dragConn:Disconnect() end); dragConn = nil end
                    if conn then pcall(function() conn:Disconnect() end) end
                    saveSoon()
                end
            end)
        end
    end)
    task.wait()
    makeSection(miscName, "INTERFACE")
    local scaleSlider = makeSlider(miscName, "Interface Scale", 50, 100, guiScale, "%",
        function() end,
        function(v) applyScale(v) end)
    local transparencySlider = makeSlider(miscName, "Interface Transparency", 0, 100,
        initialTransparency, "%",
        function(v) applyGlass(v) end)
    local vibranceSlider = makeSlider(miscName, "Color Vibrance", 0, 100,
        vibrance.value, "%",
        function(v) applyVibrance(v) end)
    makeSection(miscName, "AUTOMATION")
    local autoReconnectToggle = makeToggle(miscName, "Auto Reconnect", opts.autoReconnect ~= false, function(v)
        if type(opts.onAutoReconnect) == "function" then
            pcall(opts.onAutoReconnect, v)
        else
            IgnisGUI.setAutoReconnect(v, opts.reconnectDelay)
        end
    end)
    local autoExecuteToggle = makeToggle(miscName, "Auto Execute", autoExecuteEnabled, function(v)
        autoExecuteEnabled = v
        IgnisGUI._autoExecute = v
        if v then
            pcall(IgnisGUI.queueAutoexecute)
        else
            pcall(IgnisGUI.clearAutoexecute)
        end
        if type(opts.onAutoExecute) == "function" then
            pcall(opts.onAutoExecute, v)
        end
    end)
    if type(opts.onAutoReconnect) ~= "function" then
        IgnisGUI.setAutoReconnect(opts.autoReconnect ~= false, opts.reconnectDelay)
    end
    IgnisGUI._autoExecute = autoExecuteEnabled
    if autoExecuteEnabled and type(opts.onAutoExecute) ~= "function" then
        pcall(IgnisGUI.queueAutoexecute)
    end
    collectGuiConfig = function()
        return {
            ["Interface Scale"] = scalePct,
            ["Interface Transparency"] = glassPct,
            ["Color Vibrance"] = vibrance.value,
            ["Auto Reconnect"] = autoReconnectToggle and autoReconnectToggle.get() or false,
            ["Auto Execute"] = autoExecuteToggle and autoExecuteToggle.get() or false,
        }
    end
    makeSection(miscName, "PERFORMANCE")
    makeToggle(miscName, "Boost FPS", opts.fpsBoost == true, function(v)
        fpsBoost.wanted = v
        if activeState then applyFpsBoost(v) end
        if type(opts.onFpsBoost) == "function" then pcall(opts.onFpsBoost, v) end
    end)
    fpsBoost.wanted = opts.fpsBoost == true
    if fpsBoost.wanted and activeState then applyFpsBoost(true) end
    makeSection(miscName, "SERVER")
    local hopBtn, rejoinBtn, lowestBtn
    local function runServerAction(btn, idle, fn)
        if btn.Text ~= idle then return end
        btn.Text = "Working..."
        task.spawn(function()
            local ok = pcall(fn)
            if btn.Parent then
                btn.Text = ok and idle or "Failed"
            end
            task.delay(2, function()
                if btn.Parent then btn.Text = idle end
            end)
        end)
    end
    hopBtn = makeButton(miscName, "Server Hop", "Hop", function()
        runServerAction(hopBtn, "Hop", serverHop)
    end)
    rejoinBtn = makeButton(miscName, "Rejoin Server", "Rejoin", function()
        runServerAction(rejoinBtn, "Rejoin", rejoinServer)
    end)
    lowestBtn = makeButton(miscName, "Join Lowest Server", "Join", function()
        runServerAction(lowestBtn, "Join", joinLowestServer)
    end)
    makeSection(miscName, "CONFIG")
    makeKeybind(miscName, "Toggle GUI", toggleKeyName or "None", function(k)
        toggleKeyName = k
        if type(opts.onToggleKeyChanged) == "function" then pcall(opts.onToggleKeyChanged, k) end
    end, function(k)
        toggleKeyName = k
    end)
    local function loadGuiConfig()
        if type(readfile) ~= "function" or type(isfile) ~= "function" then return false end
        local okIs, exists = pcall(isfile, guiConfigFile)
        if not okIs or not exists then return false end
        local okRead, raw = pcall(readfile, guiConfigFile)
        if not okRead or type(raw) ~= "string" then return false end
        local okDecode, data = pcall(function() return HttpService:JSONDecode(raw) end)
        if not okDecode or type(data) ~= "table" then return false end
        local changed = false
        if type(data["Interface Scale"]) == "number" then
            applyScale(data["Interface Scale"])
            if scaleSlider then scaleSlider.set(data["Interface Scale"], true) end
            changed = true
        end
        if type(data["Interface Transparency"]) == "number" then
            applyGlass(data["Interface Transparency"])
            if transparencySlider then transparencySlider.set(data["Interface Transparency"], true) end
            changed = true
        end
        if type(data["Color Vibrance"]) == "number" then
            applyVibrance(data["Color Vibrance"])
            if vibranceSlider then vibranceSlider.set(data["Color Vibrance"], true) end
            changed = true
        end
        if type(data["Auto Reconnect"]) == "boolean" and autoReconnectToggle then
            autoReconnectToggle.set(data["Auto Reconnect"], false)
            changed = true
        end
        if type(data["Auto Execute"]) == "boolean" and autoExecuteToggle then
            autoExecuteToggle.set(data["Auto Execute"], false)
            changed = true
        end
        return changed
    end
    local function loadConfig()
        isLoading = true
        local loaded = false
        if type(opts.onSave) ~= "function"
            and type(readfile) == "function" and type(isfile) == "function" then
            local okIs, exists = pcall(isfile, configFile)
            if okIs and exists then
                local okRead, raw = pcall(readfile, configFile)
                if okRead and type(raw) == "string" then
                    local okDecode, data = pcall(function() return HttpService:JSONDecode(raw) end)
                    if okDecode and type(data) == "table" then
                        for i = 1, #configRecords do
                            local rec = configRecords[i]
                            local value = data[rec.key]
                            if value ~= nil then pcall(rec.set, value) end
                        end
                        local g = data.__gui
                        if type(g) == "table" then
                            if type(g.scale) == "number" then
                                applyScale(g.scale)
                                if scaleSlider then scaleSlider.set(g.scale, true) end
                            end
                            if type(g.transparency) == "number" then
                                applyGlass(g.transparency)
                                if transparencySlider then transparencySlider.set(g.transparency, true) end
                            end
                            if type(g.vibrance) == "number" then
                                applyVibrance(g.vibrance)
                                if vibranceSlider then vibranceSlider.set(g.vibrance, true) end
                            end
                        end
                        loaded = true
                    end
                end
            end
        end
        if loadGuiConfig() then loaded = true end
        isLoading = false
        return loaded
    end
    applyGlass(initialTransparency)
    if vibrance.value > 0 then applyVibrance(vibrance.value) end
    local api = {
        gui = gui,
        window = window,
        tabs = tabs,
        theme = T,
        flame = FLAME,
    }
    function api:tab(name)
        return resolveTab(name)
    end
    function api:setActive(v, silent)
        activeState = v and true or false
        paintActive(true)
        syncFpsBoost()
        if not silent and opts.onActiveToggle then
            pcall(opts.onActiveToggle, activeState)
        end
    end
    function api:isActive()
        return activeState
    end
    function api:section(name, text)
        makeSection(name, text)
    end
    function api:toggle(name, text, default, callback)
        return makeToggle(name, text, default, callback)
    end
    function api:slider(name, text, min, max, default, suffix, callback, onRelease, step)
        return makeSlider(name, text, min, max, default, suffix, callback, onRelease, step)
    end
    function api:rangeSlider(name, text, min, max, defaultMin, defaultMax, suffix, callback, onRelease, step)
        return makeRangeSlider(name, text, min, max, defaultMin, defaultMax, suffix, callback, onRelease, step)
    end
    function api:dropdown(name, text, options, default, callback)
        return makeDropdown(name, text, options, default, callback)
    end
    function api:keybind(name, text, default, callback, onChange)
        return makeKeybind(name, text, default, callback, onChange)
    end
    function api:button(name, text, buttonText, callback)
        return makeButton(name, text, buttonText, callback)
    end
    function api:setTab(name)
        switchTab(name)
    end
    function api:setToggleKey(k)
        if type(k) == "string" and k ~= "" then toggleKeyName = k end
    end
    function api:toggleUI(v)
        if v == nil then return setUIVisible(not gui.Enabled) end
        return setUIVisible(v)
    end
    function api:isVisible()
        return gui.Enabled
    end
    function api:setScale(pct)
        applyScale(pct)
        if scaleSlider then scaleSlider.set(pct, true) end
        saveSoon()
    end
    function api:setTransparency(pct)
        applyGlass(pct)
        if transparencySlider then transparencySlider.set(pct, true) end
        saveSoon()
    end
    function api:setVibrance(pct)
        applyVibrance(pct)
        if vibranceSlider then vibranceSlider.set(pct, true) end
        saveSoon()
    end
    function api:save()
        return doSave()
    end
    function api:load()
        return loadConfig()
    end
    function api:getConfig()
        return (collectConfig and collectConfig()) or {}
    end
    function api:destroy()
        pcall(doSave)
        pcall(function() applyFpsBoost(false) end)
        if saveThread then pcall(task.cancel, saveThread) end
        pcall(function() bindConn:Disconnect() end)
        pcall(function() toggleConn:Disconnect() end)
        pcall(function() dragConn:Disconnect() end)
        closeAllDropdowns()
        applyVibrance(0)
        gui:Destroy()
    end
    if tabDefs[1] then
        switchTab(tabDefs[1].name)
    end
    activeBtn.Activated:Connect(function()
        activeState = not activeState
        paintActive(true)
        syncFpsBoost()
        tween(activeScale, 0.07, { Scale = 0.92 })
        task.delay(0.08, function()
            if activeScale and activeScale.Parent then
                tween(activeScale, 0.18, { Scale = 1.04 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
                task.delay(0.20, function()
                    if activeScale and activeScale.Parent then
                        tween(activeScale, 0.15, { Scale = 1 })
                    end
                end)
            end
        end)
        if opts.onActiveToggle then pcall(opts.onActiveToggle, activeState) end
        saveSoon()
    end)
    activeBtn.MouseEnter:Connect(function()
        tween(activeScale, 0.14, { Scale = 1.025 })
        tween(activeGlow, 0.16, { Transparency = 0.45 })
    end)
    activeBtn.MouseLeave:Connect(function()
        tween(activeScale, 0.16, { Scale = 1 })
        tween(activeGlow, 0.18, { Transparency = 0.72 })
    end)
    task.defer(function()
        pcall(loadConfig)
        if gui and gui.Parent then gui.Enabled = true end
    end)
    closeBtn.MouseButton1Click:Connect(function()
        local keep = false
        if opts.onClose then
            local ok, res = pcall(opts.onClose)
            keep = ok and res == true
        end
        if keep then return end
        if not gui or not gui.Parent then return end
        closeAllDropdowns()
        doSave()
        pcall(function() applyVibrance(0) end)
        pcall(function() applyFpsBoost(false) end)
        pcall(function() bindConn:Disconnect() end)
        pcall(function() toggleConn:Disconnect() end)
        pcall(function() dragConn:Disconnect() end)
        TweenService:Create(entrance,
            TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
            { Scale = 0 }):Play()
        task.delay(0.22, function()
            if gui then gui:Destroy() end
        end)
    end)
    return api
end
if not IGNIS_EMBEDDED then
    local espEngine
    local ESP = {
        MASTER = true,
        ENABLED = false, SHOW_NAME = false, SHOW_HEALTH = false, SHOW_DIST = false,
        SHOW_SKELETON = false, SHOW_BOX = false, OUTLINE = false,
        SHOW_MOBS = false, MAX_DIST = 800,
        NAME_COLOR = Color3.fromRGB(255, 255, 255),
        MOB_NAME_COLOR = Color3.fromRGB(255, 160, 40),
        HEALTH_COLOR = Color3.fromRGB(0, 255, 100),
        SKELETON_COLOR = Color3.fromRGB(255, 140, 0),
        MOB_SKELETON_COLOR = Color3.fromRGB(255, 165, 45),
    }
    local demo = IgnisGUI.new({
        title = "IGNIS HUB",
        logoSize = 70,
        width = 440,
        height = 660,
        config = { demo = true },
        active = true,
        onActiveToggle = function(on)
            ESP.MASTER = on
        end,
        onClose = function()
            if espEngine then pcall(function() espEngine.destroy() end) end
            return false
        end,
        tabs = {
            { name = "ESP", subtitle = "Player & mob visual overlay" },
            { name = "MISC", subtitle = "Interface, config & performance" },
        },
    })
    demo:section("ESP", "ESP")
    demo:toggle("ESP", "ESP", ESP.ENABLED, function(on)
        ESP.ENABLED = on
        print("esp", on)
    end)
    demo:toggle("ESP", "Name", ESP.SHOW_NAME, function(on)
        ESP.SHOW_NAME = on
    end)
    demo:toggle("ESP", "Health Bar", ESP.SHOW_HEALTH, function(on)
        ESP.SHOW_HEALTH = on
    end)
    demo:toggle("ESP", "Distance", ESP.SHOW_DIST, function(on)
        ESP.SHOW_DIST = on
    end)
    demo:toggle("ESP", "Outline", ESP.OUTLINE, function(on)
        ESP.OUTLINE = on
    end)
    demo:toggle("ESP", "Box", ESP.SHOW_BOX, function(on)
        ESP.SHOW_BOX = on
    end)
    demo:toggle("ESP", "Show Mobs", ESP.SHOW_MOBS, function(on)
        ESP.SHOW_MOBS = on
    end)
    demo:toggle("ESP", "Skeleton", ESP.SHOW_SKELETON, function(on)
        ESP.SHOW_SKELETON = on
    end)
    demo:slider("ESP", "Max Distance", 50, 800, ESP.MAX_DIST, " studs", function(v)
        ESP.MAX_DIST = v
    end)
    local function createESPEngine(config)
        local RunService = game:GetService("RunService")
        local cam = workspace.CurrentCamera
        local worldToViewportPoint = cam and cam.WorldToViewportPoint
        local ESP_HZ = 60
        local ESP_INTERVAL = 1 / ESP_HZ
        local ESP_THRESHOLD = ESP_INTERVAL - 0.0005
        local floor, ceil, clamp, sqrt = math.floor, math.ceil, math.clamp, math.sqrt
        local max, abs, atan2 = math.max, math.abs, math.atan2
        local RAD_TO_DEG = 180 / math.pi
        local strFormat = string.format
        local osClock = os.clock
        local tblClear = table.clear
        local udim2FromOffset, udim2New = UDim2.fromOffset, UDim2.new
        local vec3New = Vector3.new
        local color3FromRGB = Color3.fromRGB
        local instNew = Instance.new
        local LOW_HP_COLOR = color3FromRGB(235, 85, 75)
        local R15_BONES = {
            {"Head", "LowerTorso"},
            {"UpperTorso", "LeftLowerArm"}, {"LeftLowerArm", "LeftHand"},
            {"UpperTorso", "RightLowerArm"}, {"RightLowerArm", "RightHand"},
            {"LowerTorso", "LeftLowerLeg"}, {"LeftLowerLeg", "LeftFoot"},
            {"LowerTorso", "RightLowerLeg"}, {"RightLowerLeg", "RightFoot"},
        }
        local R6_BONES = {
            {"Head", "Torso"}, {"Torso", "Left Arm"}, {"Torso", "Right Arm"},
            {"Torso", "Left Leg"}, {"Torso", "Right Leg"},
        }
        local ESP_BODY_PARTS = {
            "Head", "UpperTorso", "LowerTorso", "Torso",
            "LeftLowerArm", "LeftHand",
            "RightLowerArm", "RightHand",
            "LeftLowerLeg", "LeftFoot",
            "RightLowerLeg", "RightFoot",
            "Left Arm", "Right Arm", "Left Leg", "Right Leg",
        }
        local PART_CACHE_TTL = 0.6
        local partCaches = setmetatable({}, { __mode = "k" })
        -- pc tuple slots:
        -- [1]=stamp, [2]=hum, [3]=root, [4]=topOffset, [5]=drop, [6]=bboxOk,
        -- [7]=skelParts, [8]=nParts, [9]=boneA, [10]=boneB, [11]=nBones, [12]=name
        local function buildPartCache(char, now)
            local hum = char:FindFirstChildOfClass("Humanoid")
            local root = char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart
            if not hum or not root then
                local empty = { now, hum, root, 3.15, 2.8, false, nil, 0, nil, nil, 0, char.Name }
                partCaches[char] = empty
                return empty
            end
            local byName = {}
            for i = 1, #ESP_BODY_PARTS do
                local nm = ESP_BODY_PARTS[i]
                local part = char:FindFirstChild(nm)
                if part and part:IsA("BasePart") then
                    byName[nm] = part
                end
            end
            local rp = root.Position
            local rpy = rp.Y
            local head = byName.Head or byName.UpperTorso or byName.Torso
            local topOffset = 3.15
            local bboxOk = false
            if head then
                local hp = head.Position
                if abs(hp.X - rp.X) <= 4 and abs(hp.Z - rp.Z) <= 4 then
                    bboxOk = true
                    topOffset = clamp((hp.Y + head.Size.Y * 0.5) - rpy, 0.5, 5) + 0.35
                end
            end
            local foot1 = byName.LeftFoot or byName.LeftLowerLeg or byName["Left Leg"]
            local foot2 = byName.RightFoot or byName.RightLowerLeg or byName["Right Leg"]
            local feetY = nil
            if foot1 then feetY = foot1.Position.Y - foot1.Size.Y * 0.5 end
            if foot2 then
                local b2 = foot2.Position.Y - foot2.Size.Y * 0.5
                if not feetY or b2 < feetY then feetY = b2 end
            end
            local drop = feetY and clamp(rpy - feetY, 0.5, 6) or 2.8
            local bones = (byName.UpperTorso ~= nil) and R15_BONES or R6_BONES
            local skelParts, partIdx, boneA, boneB = {}, {}, {}, {}
            local nParts, nBones = 0, 0
            for i = 1, #bones do
                local pair = bones[i]
                local pA, pB = byName[pair[1]], byName[pair[2]]
                if pA and pB then
                    local ia = partIdx[pA]
                    if not ia then
                        nParts = nParts + 1
                        skelParts[nParts] = pA
                        partIdx[pA] = nParts
                        ia = nParts
                    end
                    local ib = partIdx[pB]
                    if not ib then
                        nParts = nParts + 1
                        skelParts[nParts] = pB
                        partIdx[pB] = nParts
                        ib = nParts
                    end
                    nBones = nBones + 1
                    boneA[nBones] = ia
                    boneB[nBones] = ib
                end
            end
            local c = {
                now, hum, root, topOffset, drop, bboxOk,
                skelParts, nParts, boneA, boneB, nBones, char.Name,
            }
            partCaches[char] = c
            return c
        end
        local MOB_SCAN_TTL = 0.5
        local PLAYER_SCAN_TTL = 0.3
        local cachedMobs, mobSeen, playerCharSet = {}, {}, {}
        local cachedPlayers = {}
        local lastMobScan = -1
        local lastPlayerScan = -1
        local function scanMobs(now, players)
            if (now - lastMobScan) < MOB_SCAN_TTL then
                return cachedMobs
            end
            lastMobScan = now
            tblClear(cachedMobs)
            tblClear(mobSeen)
            tblClear(playerCharSet)
            local myChar = player.Character
            if myChar then playerCharSet[myChar] = true end
            for i = 1, #players do
                local ch = players[i].Character
                if ch then playerCharSet[ch] = true end
            end
            local count = 0
            local wsChildren = workspace:GetChildren()
            for i = 1, #wsChildren do
                if count >= 50 then break end
                local obj = wsChildren[i]
                local cls = obj.ClassName
                if cls == "Model" then
                    if not playerCharSet[obj] and not mobSeen[obj] then
                        local pc = partCaches[obj]
                        if not pc or (now - pc[1]) >= PART_CACHE_TTL then
                            pc = buildPartCache(obj, now)
                        end
                        local hum = pc[2]
                        if hum and pc[3] and hum.Health > 0 then
                            mobSeen[obj] = true
                            count = count + 1
                            cachedMobs[count] = obj
                        end
                    end
                elseif cls == "Folder" then
                    local fChildren = obj:GetChildren()
                    for j = 1, #fChildren do
                        if count >= 50 then break end
                        local child = fChildren[j]
                        if child.ClassName == "Model" and not playerCharSet[child] and not mobSeen[child] then
                            local pc = partCaches[child]
                            if not pc or (now - pc[1]) >= PART_CACHE_TTL then
                                pc = buildPartCache(child, now)
                            end
                            local hum = pc[2]
                            if hum and pc[3] and hum.Health > 0 then
                                mobSeen[child] = true
                                count = count + 1
                                cachedMobs[count] = child
                            end
                        end
                    end
                end
            end
            return cachedMobs
        end
        local function wipeOld(root)
            if not root then return end
            local old = root:FindFirstChild("IGNIS_ESP_DEMO")
            if old then pcall(function() old:Destroy() end) end
        end
        wipeOld(getContainer())
        local pg = player:FindFirstChildOfClass("PlayerGui")
        if pg then wipeOld(pg) end
        pcall(function() RunService:UnbindFromRenderStep("IGNIS_ESP_DEMO") end)
        local espGui = instNew("ScreenGui")
        espGui.Name = "IGNIS_ESP_DEMO"
        espGui.ResetOnSpawn = false
        espGui.IgnoreGuiInset = true
        espGui.ZIndexBehavior = Enum.ZIndexBehavior.Global
        espGui.DisplayOrder = 11500
        pcall(function() espGui.ClipToDeviceSafeArea = false end)
        espGui.Parent = getContainer()
        local espObjects = {}
        local dOutRange = {}
        local _hlFolder = nil
        local function getHLFolder()
            if _hlFolder and _hlFolder.Parent then return _hlFolder end
            local f = instNew("Folder")
            f.Name = "IGNIS_ESP_HIGHLIGHTS"
            f.Parent = espGui
            _hlFolder = f
            return f
        end
        local function colorToHex(c)
            return strFormat("%02X%02X%02X",
                floor(clamp(c.R, 0, 1) * 255 + 0.5),
                floor(clamp(c.G, 0, 1) * 255 + 0.5),
                floor(clamp(c.B, 0, 1) * 255 + 0.5))
        end
        local HEX_NAME = colorToHex(config.NAME_COLOR)
        local DEFAULT_HEX_HP = colorToHex(config.HEALTH_COLOR)
        local outlineObjects = {}
        local outlineState = {}
        local hasOutlines = false
        local outlineUsed = 0
        local function setOutline(target, on)
            local hl = outlineObjects[target]
            if on then
                if not hl then
                    hl = instNew("Highlight")
                    hl.Name = "IGNIS_ESP_HIGHLIGHT"
                    hl.FillTransparency = 1
                    hl.OutlineColor = color3FromRGB(255, 140, 0)
                    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                    hl.Adornee = target
                    hl.Parent = getHLFolder()
                    outlineObjects[target] = hl
                    outlineState[target] = true
                    hasOutlines = true
                elseif not outlineState[target] then
                    outlineState[target] = true
                    hl.Enabled = true
                end
            elseif hl and outlineState[target] then
                outlineState[target] = false
                hl.Enabled = false
            end
        end
        local function clearOutlines()
            if not hasOutlines then return end
            hasOutlines = false
            for t, hl in pairs(outlineObjects) do
                pcall(function() hl:Destroy() end)
                outlineObjects[t] = nil
                outlineState[t] = nil
            end
        end
        -- d array slots:
        -- [1]=nameLbl, [2]=box, [3]=hpBg, [4]=hp, [5]=hpBgStroke, [6]=distLbl,
        -- [7]=hidden, [8]=isPlayer, [9]=vName, [10]=vHealth, [11]=vDist, [12]=vBox, [13]=skelShown,
        -- [14]=nameX, [15]=nameY, [16]=hpX, [17]=hpY, [18]=distX, [19]=distY,
        -- [20]=boxX, [21]=boxY, [22]=boxW, [23]=boxH,
        -- [24]=lastName, [25]=lastNameColor, [26]=lastPct, [27]=hexHP, [28]=lastHex,
        -- [29]=lastDm, [30]=lastHm, [31]=skelColor, [32]=lines,
        -- [33]=skelX, [34]=skelY, [35]=skelOn, [36]=skelMoved,
        -- [37]=lineX, [38]=lineY, [39]=lineL, [40]=lineR, [41]=lineV
        local function hideSkeleton(d)
            local lines = d[32]
            if not lines then return end
            local lineV = d[41]
            for i = 1, #lines do
                if lineV[i] then
                    lineV[i] = false
                    lines[i].Visible = false
                end
            end
        end
        local function hideESP(d)
            if not d or d[7] then return end
            d[7] = true
            if d[9] then d[9] = false; d[1].Visible = false end
            if d[10] then d[10] = false; d[3].Visible = false end
            if d[11] then d[11] = false; d[6].Visible = false end
            if d[12] then d[12] = false; d[2].Visible = false end
            if d[13] then d[13] = false; hideSkeleton(d) end
        end
        local function createESP(target, isPlayer)
            local nameLbl = instNew("TextLabel")
            nameLbl.Name = "Name"; nameLbl.AnchorPoint = Vector2.new(0.5, 0)
            nameLbl.BackgroundTransparency = 1; nameLbl.BorderSizePixel = 0
            nameLbl.Size = udim2FromOffset(220, 16)
            nameLbl.Font = Enum.Font.GothamBold; nameLbl.TextSize = 13
            nameLbl.TextColor3 = config.NAME_COLOR
            nameLbl.TextStrokeColor3 = color3FromRGB(0, 0, 0)
            nameLbl.TextStrokeTransparency = 0.35
            nameLbl.TextXAlignment = Enum.TextXAlignment.Center
            nameLbl.ZIndex = 6; nameLbl.Visible = false; nameLbl.Parent = espGui
            local box = instNew("Frame")
            box.Name = "Box"; box.AnchorPoint = Vector2.new(0.5, 0)
            box.BackgroundTransparency = 1; box.BorderSizePixel = 0; box.ZIndex = 2
            box.Visible = false; box.Parent = espGui
            local boxStroke = instNew("UIStroke")
            boxStroke.Color = isPlayer and config.SKELETON_COLOR or config.MOB_SKELETON_COLOR
            boxStroke.Thickness = 2; boxStroke.Transparency = 0.35; boxStroke.Parent = box
            instNew("UICorner", box).CornerRadius = UDim.new(0, 2)
            local hpBg = instNew("Frame")
            hpBg.Name = "HpBg"; hpBg.AnchorPoint = Vector2.new(0.5, 0)
            hpBg.Size = udim2FromOffset(68, 5)
            hpBg.BackgroundColor3 = color3FromRGB(18, 18, 18); hpBg.BackgroundTransparency = 0.2
            hpBg.BorderSizePixel = 0; hpBg.ClipsDescendants = true; hpBg.ZIndex = 4
            hpBg.Visible = false; hpBg.Parent = espGui
            instNew("UICorner", hpBg).CornerRadius = UDim.new(1, 0)
            local hpBgStroke = instNew("UIStroke")
            hpBgStroke.Color = config.HEALTH_COLOR; hpBgStroke.Thickness = 1
            hpBgStroke.Transparency = 0.6; hpBgStroke.Parent = hpBg
            local hp = instNew("Frame")
            hp.Name = "Hp"; hp.BackgroundColor3 = config.HEALTH_COLOR; hp.BorderSizePixel = 0
            hp.Size = udim2New(1, 0, 1, 0); hp.ZIndex = 5; hp.Parent = hpBg
            instNew("UICorner", hp).CornerRadius = UDim.new(1, 0)
            local dist = instNew("TextLabel")
            dist.Name = "Dist"; dist.AnchorPoint = Vector2.new(0.5, 0)
            dist.BackgroundTransparency = 1; dist.BorderSizePixel = 0
            dist.Size = udim2FromOffset(220, 14)
            dist.Font = Enum.Font.GothamBold; dist.TextSize = 12
            dist.TextColor3 = config.NAME_COLOR
            dist.TextStrokeColor3 = color3FromRGB(0, 0, 0); dist.TextStrokeTransparency = 0.35
            dist.TextXAlignment = Enum.TextXAlignment.Center
            dist.ZIndex = 4; dist.Visible = false; dist.RichText = true; dist.Parent = espGui
            local d = {
                nameLbl, box, hpBg, hp, hpBgStroke, dist,
                true, isPlayer, false, false, false, false, false,
                0, 0, 0, 0, 0, 0,
                0, 0, 0, 0,
                "", nil, -1, DEFAULT_HEX_HP, "",
                -1, -1, config.SKELETON_COLOR, false,
                {}, {}, {}, {},
                {}, {}, {}, {}, {},
            }
            espObjects[target] = d
            return d
        end
        local function destroyESP(target)
            local d = espObjects[target]; if not d then return end
            local lines = d[32]
            if lines then
                for i = 1, #lines do pcall(function() lines[i]:Destroy() end) end
                d[32] = false
            end
            if d[1] then pcall(function() d[1]:Destroy() end) end
            if d[2] then pcall(function() d[2]:Destroy() end) end
            if d[3] then pcall(function() d[3]:Destroy() end) end
            if d[6] then pcall(function() d[6]:Destroy() end) end
            espObjects[target] = nil
        end
        local function destroyAllESP()
            for k in pairs(espObjects) do destroyESP(k) end
            tblClear(espObjects)
        end
        local function renderSkeleton(d, color, pc)
            local nBones = pc[11]
            if not nBones or nBones == 0 then
                if d[13] then d[13] = false; hideSkeleton(d) end
                return
            end
            d[13] = true
            local colorChanged = (d[31] ~= color)
            if colorChanged then d[31] = color end
            local lines = d[32]
            local lineX, lineY, lineL, lineR, lineV = d[37], d[38], d[39], d[40], d[41]
            if not lines then
                lines = {}
                d[32] = lines
            end
            for i = #lines + 1, nBones do
                local line = instNew("Frame")
                line.AnchorPoint = Vector2.new(0.5, 0.5)
                line.BackgroundColor3 = color
                line.BackgroundTransparency = 0.15
                line.BorderSizePixel = 0; line.ZIndex = 3
                line.Visible = false; line.Parent = espGui
                lines[i] = line
                lineX[i], lineY[i], lineL[i], lineR[i], lineV[i] = 0, 0, 0, -999, false
            end
            local skelParts, nParts = pc[7], pc[8]
            local sx, sy, son, smoved = d[33], d[34], d[35], d[36]
            for i = 1, nParts do
                local sp, on = worldToViewportPoint(cam, skelParts[i].Position)
                if on then
                    local px = floor(sp.X * 0.5 + 0.5) * 2
                    local py = floor(sp.Y * 0.5 + 0.5) * 2
                    if sx[i] ~= px or sy[i] ~= py or not son[i] then
                        sx[i] = px; sy[i] = py; son[i] = true; smoved[i] = true
                    else
                        smoved[i] = false
                    end
                else
                    son[i] = false; smoved[i] = true
                end
            end
            local boneA, boneB = pc[9], pc[10]
            for i = 1, nBones do
                local ia, ib = boneA[i], boneB[i]
                if son[ia] and son[ib] then
                    if not lineV[i] or colorChanged or smoved[ia] or smoved[ib] then
                        local line = lines[i]
                        local ax, ay = sx[ia], sy[ia]
                        local bx, by = sx[ib], sy[ib]
                        local dx, dy = bx - ax, by - ay
                        local lenSq = dx * dx + dy * dy
                        if lenSq >= 4 then
                            if not lineV[i] then lineV[i] = true; line.Visible = true end
                            if colorChanged then line.BackgroundColor3 = color end
                            local mx = floor((ax + bx) * 0.5 + 0.5)
                            local my = floor((ay + by) * 0.5 + 0.5)
                            if lineX[i] ~= mx or lineY[i] ~= my then
                                lineX[i] = mx; lineY[i] = my
                                line.Position = udim2FromOffset(mx, my)
                            end
                            local l = floor(sqrt(lenSq) + 0.5)
                            if lineL[i] ~= l then
                                lineL[i] = l
                                line.Size = udim2FromOffset(l, 1)
                            end
                            local r = floor(atan2(dy, dx) * RAD_TO_DEG + 0.5)
                            if lineR[i] ~= r then
                                lineR[i] = r
                                line.Rotation = r
                            end
                        elseif lineV[i] then
                            lineV[i] = false; line.Visible = false
                        end
                    end
                elseif lineV[i] then
                    lineV[i] = false; lines[i].Visible = false
                end
            end
            for i = nBones + 1, #lines do
                if lineV[i] then
                    lineV[i] = false; lines[i].Visible = false
                end
            end
        end
        local espAcc = 0
        local espDrawn = false
        local mobsWereShown = false
        local lastCleanup = 0
        local fNow = 0
        local fMx, fMy, fMz = 0, 0, 0
        local fMaxDistSq = 0
        local fVpW80, fVpH80 = 0, 0
        local fShowName, fShowHealth, fShowDist, fShowBox, fShowSkel = false, false, false, false, false
        local fOutlineOn, fAny2D = false, false
        local fHpBaseColor = config.HEALTH_COLOR
        local function processTarget(target, label, nColor, sColor, isPlayer)
            local d = espObjects[target]
            local pc = partCaches[target]
            if not pc or (fNow - pc[1]) >= PART_CACHE_TTL then
                pc = buildPartCache(target, fNow)
            end
            local hum, root = pc[2], pc[3]
            if not hum or not root then
                if d then if isPlayer then hideESP(d) else destroyESP(target) end end
                return
            end
            local health = hum.Health
            if health <= 0 then
                if d then if isPlayer then hideESP(d) else destroyESP(target) end end
                return
            end
            local rp = root.Position
            local rpx, rpy, rpz = rp.X, rp.Y, rp.Z
            local ddx, ddy, ddz = rpx - fMx, rpy - fMy, rpz - fMz
            local distSq = ddx * ddx + ddy * ddy + ddz * ddz
            if distSq > fMaxDistSq then
                if d and not d[7] then hideESP(d) end
                return
            end
            if fOutlineOn and outlineUsed < 31 then
                dOutRange[target] = true
                outlineUsed = outlineUsed + 1
                setOutline(target, true)
            end
            if not fAny2D then
                if d and not d[7] then hideESP(d) end
                return
            end
            local topScreen = worldToViewportPoint(cam, vec3New(rpx, rpy + pc[4], rpz))
            if topScreen.Z <= 0 then
                if d and not d[7] then hideESP(d) end
                return
            end
            local bottomScreen = worldToViewportPoint(cam, vec3New(rpx, rpy - pc[5], rpz))
            if bottomScreen.Z <= 0 then
                if d and not d[7] then hideESP(d) end
                return
            end
            local topSY = topScreen.Y
            local botSX, botSY = bottomScreen.X, bottomScreen.Y
            if botSX < -80 or botSX > fVpW80 or botSY < -80 or topSY > fVpH80 then
                if d and not d[7] then hideESP(d) end
                return
            end
            if not d then d = createESP(target, isPlayer) end
            d[7] = false
            local cx = floor(botSX * 0.5 + 0.5) * 2
            local topYInt = floor(topSY * 0.5 + 0.5) * 2
            local botYInt = floor(botSY * 0.5 + 0.5) * 2
            local cursorY = max(botYInt, topYInt + 10) + 6
            if d[9] ~= fShowName then d[9] = fShowName; d[1].Visible = fShowName end
            if fShowName then
                local lbl = label or pc[12]
                if d[24] ~= lbl then d[24] = lbl; d[1].Text = lbl end
                if d[25] ~= nColor then d[25] = nColor; d[1].TextColor3 = nColor end
                local ny = topYInt - 16
                if d[14] ~= cx or d[15] ~= ny then
                    d[14] = cx; d[15] = ny
                    d[1].Position = udim2FromOffset(cx, ny)
                end
            end
            if d[10] ~= fShowHealth then d[10] = fShowHealth; d[3].Visible = fShowHealth end
            if fShowHealth then
                local pct = floor(clamp(health / max(hum.MaxHealth, 1), 0, 1) * 100 + 0.5) * 0.01
                if d[26] ~= pct then
                    d[26] = pct
                    local hpColor = fHpBaseColor:Lerp(LOW_HP_COLOR, 1 - pct)
                    d[4].BackgroundColor3 = hpColor; d[5].Color = hpColor
                    d[4].Size = udim2New(pct, 0, 1, 0); d[27] = colorToHex(hpColor)
                end
                local hpy = cursorY + 2
                if d[16] ~= cx or d[17] ~= hpy then
                    d[16] = cx; d[17] = hpy
                    d[3].Position = udim2FromOffset(cx, hpy)
                end
                cursorY = cursorY + 9
            end
            local vis = (fShowDist or fShowHealth)
            if d[11] ~= vis then d[11] = vis; d[6].Visible = vis end
            if vis then
                local dm = fShowDist and (floor(sqrt(distSq) * 0.5 + 0.5) * 2) or -1
                local hm = fShowHealth and ceil(health) or -1
                local hexHP = d[27]
                if d[29] ~= dm or d[30] ~= hm or d[28] ~= hexHP then
                    d[29], d[30], d[28] = dm, hm, hexHP
                    if dm >= 0 and hm >= 0 then
                        d[6].Text = '<font color="#' .. HEX_NAME .. '">' .. dm .. 'm</font>  |  <font color="#' .. hexHP .. '">' .. hm .. ' HP</font>'
                    elseif dm >= 0 then
                        d[6].Text = '<font color="#' .. HEX_NAME .. '">' .. dm .. 'm</font>'
                    elseif hm >= 0 then
                        d[6].Text = '<font color="#' .. hexHP .. '">' .. hm .. ' HP</font>'
                    else
                        d[6].Text = ""
                    end
                end
                local dy = cursorY + 2
                if d[18] ~= cx or d[19] ~= dy then
                    d[18] = cx; d[19] = dy
                    d[6].Position = udim2FromOffset(cx, dy)
                end
            end
            if fShowBox then
                if not d[12] then d[12] = true; d[2].Visible = true end
                local bh = max(botYInt - topYInt, 8)
                local bw = max(floor(bh * 0.26 + 0.5) * 2, 12)
                if d[20] ~= cx or d[21] ~= topYInt then
                    d[20] = cx; d[21] = topYInt
                    d[2].Position = udim2FromOffset(cx, topYInt)
                end
                if d[22] ~= bw or d[23] ~= bh then
                    d[22] = bw; d[23] = bh
                    d[2].Size = udim2FromOffset(bw, bh)
                end
            elseif d[12] then
                d[12] = false
                d[2].Visible = false
            end
            if fShowSkel and pc[6] then
                renderSkeleton(d, sColor, pc)
            elseif d[13] then
                d[13] = false; hideSkeleton(d)
            end
        end
        RunService:BindToRenderStep("IGNIS_ESP_DEMO", Enum.RenderPriority.Last.Value + 100, function(dt)
            espAcc = espAcc + dt
            if espAcc < ESP_THRESHOLD then return end
            espAcc = espAcc - ESP_INTERVAL
            if espAcc > ESP_INTERVAL then espAcc = ESP_INTERVAL end
            if espAcc < 0 then espAcc = 0 end
            if not config.ENABLED or config.MASTER == false then
                if espDrawn then
                    espDrawn = false
                    for _, d in pairs(espObjects) do hideESP(d) end
                    clearOutlines()
                end
                return
            end
            fShowName = config.SHOW_NAME
            fShowHealth = config.SHOW_HEALTH
            fShowDist = config.SHOW_DIST
            fShowBox = config.SHOW_BOX
            fShowSkel = config.SHOW_SKELETON
            fOutlineOn = config.OUTLINE
            fAny2D = fShowName or fShowHealth or fShowDist or fShowBox or fShowSkel
            if not fAny2D and not fOutlineOn then
                if espDrawn then
                    espDrawn = false
                    for _, d in pairs(espObjects) do hideESP(d) end
                    clearOutlines()
                end
                return
            end
            local cc = workspace.CurrentCamera
            if cc and cc ~= cam then
                cam = cc
                worldToViewportPoint = cam.WorldToViewportPoint
            end
            if not cam then return end
            local now = osClock()
            fNow = now
            local myChar = player.Character
            if not myChar then
                if espDrawn then
                    espDrawn = false
                    for _, d in pairs(espObjects) do hideESP(d) end
                    clearOutlines()
                end
                return
            end
            local myPc = partCaches[myChar]
            if not myPc or (now - myPc[1]) >= PART_CACHE_TTL then
                myPc = buildPartCache(myChar, now)
            end
            local myRoot = myPc[3]
            if not myRoot then
                if espDrawn then
                    espDrawn = false
                    for _, d in pairs(espObjects) do hideESP(d) end
                    clearOutlines()
                end
                return
            end
            espDrawn = true
            local mpos = myRoot.Position
            fMx, fMy, fMz = mpos.X, mpos.Y, mpos.Z
            local maxDist = config.MAX_DIST
            fMaxDistSq = maxDist * maxDist
            local vp = cam.ViewportSize
            fVpW80, fVpH80 = vp.X + 80, vp.Y + 80
            local nameColor = config.NAME_COLOR
            local mobNameColor = config.MOB_NAME_COLOR
            fHpBaseColor = config.HEALTH_COLOR
            local skelColor = config.SKELETON_COLOR
            local mobSkelColor = config.MOB_SKELETON_COLOR
            if fOutlineOn then
                tblClear(dOutRange)
                outlineUsed = 0
            elseif hasOutlines then
                clearOutlines()
            end
            if (now - lastPlayerScan) >= PLAYER_SCAN_TTL then
                lastPlayerScan = now
                cachedPlayers = Players:GetPlayers()
            end
            local players = cachedPlayers
            for i = 1, #players do
                local p = players[i]
                if p ~= player then
                    local ch = p.Character
                    if ch then
                        processTarget(ch, p.Name, nameColor, skelColor, true)
                    end
                end
            end
            if config.SHOW_MOBS then
                mobsWereShown = true
                local mobs = scanMobs(now, players)
                for i = 1, #mobs do
                    local m = mobs[i]
                    if m.Parent then
                        processTarget(m, nil, mobNameColor, mobSkelColor, false)
                    end
                end
            elseif mobsWereShown then
                mobsWereShown = false
                for _, d in pairs(espObjects) do
                    if not d[8] then hideESP(d) end
                end
            end
            if fOutlineOn and hasOutlines then
                for t, hl in pairs(outlineObjects) do
                    if not dOutRange[t] and outlineState[t] then
                        outlineState[t] = false
                        hl.Enabled = false
                    end
                end
            end
            if (now - lastCleanup) >= 1.0 then
                lastCleanup = now
                for target in pairs(espObjects) do
                    if not target.Parent then destroyESP(target) end
                end
                if hasOutlines then
                    for t, hl in pairs(outlineObjects) do
                        if not t.Parent then
                            pcall(function() hl:Destroy() end)
                            outlineObjects[t] = nil
                            outlineState[t] = nil
                        end
                    end
                end
            end
        end)
        local conn = Players.PlayerRemoving:Connect(function(p)
            lastPlayerScan = -1
            if p.Character then destroyESP(p.Character) end
        end)
        return {
            destroy = function()
                pcall(function() RunService:UnbindFromRenderStep("IGNIS_ESP_DEMO") end)
                pcall(function() conn:Disconnect() end)
                destroyAllESP()
                clearOutlines()
                if espGui then espGui:Destroy() end
            end,
        }
    end
    espEngine = createESPEngine(ESP)
end
if getgenv then
    pcall(function() getgenv().IgnisGUI = IgnisGUI end)
end
