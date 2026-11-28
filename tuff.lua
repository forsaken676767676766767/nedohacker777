-- ЕСЛИ ТЫ ЭТО ЧИТАЕШ, ТО Я ТЕБЯ НЕНАВИЖУ /IF YOURE READING THIS, THEN I HATE YOU
-- N0EZ HUB (Luau), Obsidian UI

-- ===== Console Print =====
print("N0EZ HUB - Loading, Wait around 10 seconds to load. Might take some time!")
print("join https://discord.gg/EDGzDkQAN")

-- ===== Executor check =====
do
    local ok, executorName = pcall(function()
        if identifyexecutor then
            return identifyexecutor()
        end
        return nil
    end)

    if ok and executorName and string.find(string.lower(executorName), "xeno", 1, true) then
        local KickPlayers = game:GetService("Players")
        local KickLocalPlayer = KickPlayers.LocalPlayer
        if not KickLocalPlayer then
            KickPlayers.PlayerAdded:Wait()
            KickLocalPlayer = KickPlayers.LocalPlayer
        end
        KickLocalPlayer:Kick("N0EZ HUB - Xeno not supported! Try solara, if doesnt load after 30 seconds on solara, try using other executors!")
        return
    end
end

-- ===== Changelog: edit this list on updates =====
local CHANGELOG = {
    "v1.0 - Initial release: Main, Player, ESP, Camera, Bypass tabs",
    "v1.0 - Larry ESP: red box, tracer, distance text on model \"Mutant\"",
    "v1.0 - Player ESP: blue box, tracer, username text on other players (Head/HumanoidRootPart based)",
    "v1.0 - Camera: custom FOV, Fullbright",
    "v1.0 - Bypass: Anticheat Bypass (Adonis), Bypass Closet QTE, Anti Cold, Infinite O2, Velocity Manipulation (noclip)",
    "v1.0 - Player: Speedhack (tpwalk), Force FOV",
}

-- ===== Game gate =====
if not game:IsLoaded() then game.Loaded:Wait() end

local ALLOWED_GAME_ID = 4987467534 -- Residence Massacre
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
while not LocalPlayer do
    Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
    LocalPlayer = Players.LocalPlayer
end

if game.GameId ~= ALLOWED_GAME_ID then
    LocalPlayer:Kick("N0EZ HUB: game not supported")
    return
end

-- ===== Username blocklist =====
local BLOCKED_USERNAMES = {
    ["tsarinam"] = true,
    ["mistergamer_67"] = true,
}

if BLOCKED_USERNAMES[string.lower(LocalPlayer.Name)] then
    LocalPlayer:Kick("Heh, Tried patching, Not today buddy.")
    return
end

-- ===== Library =====
local repo = "https://raw.githubusercontent.com/deividcomsono/Obsidian/main/"
local Library      = loadstring(game:HttpGet(repo .. "Library.lua"))()
local ThemeManager = loadstring(game:HttpGet(repo .. "addons/ThemeManager.lua"))()
local SaveManager  = loadstring(game:HttpGet(repo .. "addons/SaveManager.lua"))()

local Options = Library.Options
local Toggles = Library.Toggles

local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Lighting         = game:GetService("Lighting")

local Window = Library:CreateWindow({
    Title = "67k Tools",
    Footer = "Obsidian template",
    NotifySide = "Right",
    ShowCustomCursor = true,
})

local Tabs = {
    Main      = Window:AddTab("Main", "user"),
    Player    = Window:AddTab("Player", "footprints"),
    ESP       = Window:AddTab("ESP", "eye"),
    Camera    = Window:AddTab("Camera", "camera"),
    Bypass    = Window:AddTab("Bypass", "shield"),
    Changelog = Window:AddTab("Changelog", "scroll-text"),
    Settings  = Window:AddTab("UI Settings", "settings"),
}

-- ===== Main tab: add groupboxes and controls here =====
-- local Group = Tabs.Main:AddLeftGroupbox("Group name")
-- Group:AddToggle("MyToggle", { Text = "My toggle", Default = false })

-- ===== Player tab =====
local SpeedhackConnection
local ForceFovOriginal   -- number, nil while Force FOV is off
local ForceFovConnection

-- ----- Speedhack (tpwalk) -----
-- Moves the character by stepping HumanoidRootPart.CFrame along the move direction each frame,
-- instead of changing Humanoid.WalkSpeed, which some anticheats read directly.
local function speedhackStop()
    if SpeedhackConnection then
        SpeedhackConnection:Disconnect()
        SpeedhackConnection = nil
    end
end

local function speedhackStart()
    speedhackStop()
    SpeedhackConnection = RunService.Heartbeat:Connect(function(dt)
        local character = LocalPlayer.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        local root = character and character:FindFirstChild("HumanoidRootPart")
        if not (humanoid and root) or humanoid.Health <= 0 then return end

        local move = humanoid.MoveDirection
        if move.Magnitude > 0 then
            root.CFrame = root.CFrame + move.Unit * Options.SpeedhackValue.Value * dt
        end
    end)
end

-- ----- Force FOV -----
local function forceFovStop()
    if ForceFovConnection then
        ForceFovConnection:Disconnect()
        ForceFovConnection = nil
    end
    local camera = workspace.CurrentCamera
    if camera and ForceFovOriginal then camera.FieldOfView = ForceFovOriginal end
    ForceFovOriginal = nil
end

local function forceFovStart()
    forceFovStop()
    ForceFovConnection = RunService.RenderStepped:Connect(function()
        local camera = workspace.CurrentCamera
        if not camera then return end
        if ForceFovOriginal == nil then ForceFovOriginal = camera.FieldOfView end
        camera.FieldOfView = Options.ForceFovValue.Value
    end)
end

local PlayerGroup = Tabs.Player:AddLeftGroupbox("Player")

PlayerGroup:AddToggle("Speedhack", {
    Text = "Speedhack",
    Default = false,
    Tooltip = "tpwalk: steps your position along your move direction each frame",
    Callback = function(enabled)
        if enabled then speedhackStart() else speedhackStop() end
    end,
})
PlayerGroup:AddSlider("SpeedhackValue", {
    Text = "Speed",
    Default = 32, Min = 16, Max = 300, Rounding = 0,
    Suffix = " st/s",
    Tooltip = "Uncalibrated: high values are easier for the game to detect",
})

PlayerGroup:AddToggle("ForceFov", {
    Text = "Force FOV",
    Default = false,
    Callback = function(enabled)
        if enabled then forceFovStart() else forceFovStop() end
    end,
})
PlayerGroup:AddSlider("ForceFovValue", {
    Text = "Forced FOV",
    Default = 90, Min = 30, Max = 120, Rounding = 0,
    Suffix = "°",
})

-- ===== ESP tab =====
local LARRY_ESP_COLOR  = Color3.fromRGB(255, 0, 0)
local PLAYER_ESP_COLOR = Color3.fromRGB(0, 120, 255)

local function destroyDrawing(drawing)
    if not pcall(function() drawing:Remove() end) then
        pcall(function() drawing:Destroy() end)
    end
end

local function espCreateEntry(color)
    local box = Drawing.new("Square")
    box.Filled = false
    box.Thickness = 1.5
    box.Color = color
    box.Visible = false

    local tracer = Drawing.new("Line")
    tracer.Thickness = 1.5
    tracer.Color = color
    tracer.Visible = false

    local text = Drawing.new("Text")
    text.Center = true
    text.Outline = true
    text.Size = 14
    text.Color = color
    text.Visible = false

    return { Box = box, Tracer = tracer, Text = text }
end

local function espDestroyEntry(entry)
    destroyDrawing(entry.Box)
    destroyDrawing(entry.Tracer)
    destroyDrawing(entry.Text)
end

local function espHide(entry)
    entry.Box.Visible = false
    entry.Tracer.Visible = false
    entry.Text.Visible = false
end

local function espDrawBox(entry, origin, minX, minY, maxX, maxY, distance, labelText)
    local centerX = (minX + maxX) / 2

    entry.Box.Position = Vector2.new(minX, minY)
    entry.Box.Size = Vector2.new(maxX - minX, maxY - minY)
    entry.Box.Visible = true

    entry.Tracer.From = origin
    entry.Tracer.To = Vector2.new(centerX, maxY)
    entry.Tracer.Visible = true

    entry.Text.Text = string.format("%s (%d studs)", labelText, math.floor(distance + 0.5))
    entry.Text.Position = Vector2.new(centerX, minY - 16)
    entry.Text.Visible = true
end

-- Used for Larry ESP: encloses every part of the model. Fine for a fixed, non-humanoid model,
-- but inflates badly on humanoid characters wearing accessories (see espApplyCharacter below).
local function espApplyModel(camera, origin, entry, model, labelText)
    local ok, cf, size = pcall(model.GetBoundingBox, model)
    if not ok or size.Magnitude <= 0 then
        espHide(entry)
        return
    end

    local minX, minY = math.huge, math.huge
    local maxX, maxY = -math.huge, -math.huge
    local allInFront = true
    for ix = -1, 1, 2 do
        for iy = -1, 1, 2 do
            for iz = -1, 1, 2 do
                local corner = cf * CFrame.new(size.X / 2 * ix, size.Y / 2 * iy, size.Z / 2 * iz)
                local point = camera:WorldToViewportPoint(corner.Position)
                if point.Z <= 0 then
                    allInFront = false
                else
                    minX = math.min(minX, point.X)
                    minY = math.min(minY, point.Y)
                    maxX = math.max(maxX, point.X)
                    maxY = math.max(maxY, point.Y)
                end
            end
        end
    end

    local finite = minX == minX and minY == minY and maxX == maxX and maxY == maxY
        and math.abs(minX) < 1e6 and math.abs(minY) < 1e6
        and math.abs(maxX) < 1e6 and math.abs(maxY) < 1e6
    if not allInFront or not finite then
        espHide(entry)
        return
    end

    local distance = (camera.CFrame.Position - cf.Position).Magnitude
    espDrawBox(entry, origin, minX, minY, maxX, maxY, distance, labelText)
end

-- Used for Player ESP: reads Head and HumanoidRootPart directly instead of enclosing the whole
-- model, so hats, tools and other accessories can't inflate or offset the box.
-- LEG_OFFSET_STUDS (how far the feet sit below HumanoidRootPart) and BOX_WIDTH_RATIO (box width
-- as a fraction of box height) are uncalibrated guesses for a standard R15 rig; confirm both
-- against this game's actual rig in ReClass or by eyeballing the box against a character.
local LEG_OFFSET_STUDS = 3.0
local BOX_WIDTH_RATIO  = 0.55

local function espApplyCharacter(camera, origin, entry, character, labelText)
    local head = character:FindFirstChild("Head")
    local root = character:FindFirstChild("HumanoidRootPart")
    if not (head and root) then
        espHide(entry)
        return
    end

    local topWorld    = head.Position + Vector3.new(0, 0.5, 0)
    local bottomWorld = root.Position - Vector3.new(0, LEG_OFFSET_STUDS, 0)

    local topPoint = camera:WorldToViewportPoint(topWorld)
    local bottomPoint = camera:WorldToViewportPoint(bottomWorld)
    if topPoint.Z <= 0 or bottomPoint.Z <= 0 then
        espHide(entry)
        return
    end

    local minY = math.min(topPoint.Y, bottomPoint.Y)
    local maxY = math.max(topPoint.Y, bottomPoint.Y)
    local screenHeight = maxY - minY
    if screenHeight <= 0 then
        espHide(entry)
        return
    end

    local centerX = (topPoint.X + bottomPoint.X) / 2
    local halfWidth = (screenHeight * BOX_WIDTH_RATIO) / 2
    local minX = centerX - halfWidth
    local maxX = centerX + halfWidth

    local distance = (camera.CFrame.Position - root.Position).Magnitude
    espDrawBox(entry, origin, minX, minY, maxX, maxY, distance, labelText)
end

local EspGroup = Tabs.ESP:AddLeftGroupbox("ESP")

-- ----- Larry ESP (model "Mutant") -----
local LARRY_MODEL_NAME  = "Mutant"
local LARRY_MAX_TRACKED = 100

local LarryEntries = {}        -- [Model] = entry
local LarryTrackedCount = 0
local LarryConnections = {}

local function larryAddModel(model)
    if LarryEntries[model] or LarryTrackedCount >= LARRY_MAX_TRACKED then return end
    LarryEntries[model] = espCreateEntry(LARRY_ESP_COLOR)
    LarryTrackedCount += 1
end

local function larryRemoveModel(model)
    local entry = LarryEntries[model]
    if not entry then return end
    espDestroyEntry(entry)
    LarryEntries[model] = nil
    LarryTrackedCount -= 1
end

local function larryRender()
    local camera = workspace.CurrentCamera
    if not camera then return end
    local viewport = camera.ViewportSize
    local origin = Vector2.new(viewport.X / 2, viewport.Y)
    for model, entry in pairs(LarryEntries) do
        espApplyModel(camera, origin, entry, model, "LARRY")
    end
end

local function larryStop()
    for _, connection in ipairs(LarryConnections) do connection:Disconnect() end
    table.clear(LarryConnections)
    for model in pairs(LarryEntries) do larryRemoveModel(model) end
end

local function larryStart()
    larryStop()
    for _, descendant in ipairs(workspace:GetDescendants()) do
        if descendant.Name == LARRY_MODEL_NAME and descendant:IsA("Model") then
            larryAddModel(descendant)
        end
    end
    table.insert(LarryConnections, workspace.DescendantAdded:Connect(function(descendant)
        if descendant.Name == LARRY_MODEL_NAME and descendant:IsA("Model") then
            larryAddModel(descendant)
        end
    end))
    table.insert(LarryConnections, workspace.DescendantRemoving:Connect(function(descendant)
        if LarryEntries[descendant] then larryRemoveModel(descendant) end
    end))
    table.insert(LarryConnections, RunService.RenderStepped:Connect(larryRender))
end

EspGroup:AddToggle("LarryEsp", {
    Text = "Larry ESP",
    Default = false,
    Tooltip = "Red box, tracer and distance text on every model named Mutant",
    Callback = function(enabled)
        if not enabled then
            larryStop()
            return
        end
        if not (Drawing and Drawing.new) then
            Toggles.LarryEsp:SetValue(false)
            Library:Notify({ Title = "Larry ESP", Description = "Your executor has no Drawing library", Time = 5 })
            return
        end
        local ok, err = pcall(larryStart)
        if not ok then
            larryStop()
            Toggles.LarryEsp:SetValue(false)
            Library:Notify({ Title = "Larry ESP", Description = "Failed: " .. tostring(err), Time = 6 })
        end
    end,
})

-- ----- Player ESP (other players) -----
local PlayerEspEntries = {}       -- [Player] = entry
local PlayerEspConnections = {}

local function playerEspAdd(player)
    if player == LocalPlayer or PlayerEspEntries[player] then return end
    PlayerEspEntries[player] = espCreateEntry(PLAYER_ESP_COLOR)
end

local function playerEspRemove(player)
    local entry = PlayerEspEntries[player]
    if not entry then return end
    espDestroyEntry(entry)
    PlayerEspEntries[player] = nil
end

local function playerEspRender()
    local camera = workspace.CurrentCamera
    if not camera then return end
    local viewport = camera.ViewportSize
    local origin = Vector2.new(viewport.X / 2, viewport.Y)
    for player, entry in pairs(PlayerEspEntries) do
        local character = player.Character
        if character and character.Parent then
            espApplyCharacter(camera, origin, entry, character, player.Name)
        else
            espHide(entry)
        end
    end
end

local function playerEspStop()
    for _, connection in ipairs(PlayerEspConnections) do connection:Disconnect() end
    table.clear(PlayerEspConnections)
    for player in pairs(PlayerEspEntries) do playerEspRemove(player) end
end

local function playerEspStart()
    playerEspStop()
    for _, player in ipairs(Players:GetPlayers()) do
        playerEspAdd(player)
    end
    table.insert(PlayerEspConnections, Players.PlayerAdded:Connect(playerEspAdd))
    table.insert(PlayerEspConnections, Players.PlayerRemoving:Connect(playerEspRemove))
    table.insert(PlayerEspConnections, RunService.RenderStepped:Connect(playerEspRender))
end

EspGroup:AddToggle("PlayerEsp", {
    Text = "Player ESP",
    Default = false,
    Tooltip = "Blue box, tracer and username text on every other player",
    Callback = function(enabled)
        if not enabled then
            playerEspStop()
            return
        end
        if not (Drawing and Drawing.new) then
            Toggles.PlayerEsp:SetValue(false)
            Library:Notify({ Title = "Player ESP", Description = "Your executor has no Drawing library", Time = 5 })
            return
        end
        local ok, err = pcall(playerEspStart)
        if not ok then
            playerEspStop()
            Toggles.PlayerEsp:SetValue(false)
            Library:Notify({ Title = "Player ESP", Description = "Failed: " .. tostring(err), Time = 6 })
        end
    end,
})

-- ===== Camera tab =====
local FovOriginal          -- number, nil while FOV override is off
local FullbrightOriginal   -- table of saved Lighting values, nil while Fullbright is off
local CameraConnection

local function restoreFov()
    local camera = workspace.CurrentCamera
    if camera and FovOriginal then camera.FieldOfView = FovOriginal end
    FovOriginal = nil
end

local function restoreFullbright()
    if FullbrightOriginal then
        for property, value in pairs(FullbrightOriginal) do
            Lighting[property] = value
        end
    end
    FullbrightOriginal = nil
end

local function applyFov()
    local camera = workspace.CurrentCamera
    if not camera then return end
    if FovOriginal == nil then FovOriginal = camera.FieldOfView end
    camera.FieldOfView = Options.FovValue.Value
end

local function applyFullbright()
    if FullbrightOriginal == nil then
        FullbrightOriginal = {
            Brightness     = Lighting.Brightness,
            ClockTime      = Lighting.ClockTime,
            FogEnd         = Lighting.FogEnd,
            GlobalShadows  = Lighting.GlobalShadows,
            Ambient        = Lighting.Ambient,
            OutdoorAmbient = Lighting.OutdoorAmbient,
        }
    end
    Lighting.Brightness     = 2
    Lighting.ClockTime      = 14
    Lighting.FogEnd         = 100000
    Lighting.GlobalShadows  = false
    Lighting.Ambient        = Color3.fromRGB(178, 178, 178)
    Lighting.OutdoorAmbient = Color3.fromRGB(178, 178, 178)
end

local CameraGroup   = Tabs.Camera:AddLeftGroupbox("Camera")
local LightingGroup = Tabs.Camera:AddRightGroupbox("Lighting")

CameraGroup:AddToggle("FovEnabled", {
    Text = "Custom FOV",
    Default = false,
    Callback = function(enabled)
        if not enabled then restoreFov() end
    end,
})

CameraGroup:AddSlider("FovValue", {
    Text = "Field of view",
    Default = 70, Min = 30, Max = 120, Rounding = 0,
    Suffix = "°",
})

LightingGroup:AddToggle("Fullbright", {
    Text = "Fullbright",
    Default = false,
    Tooltip = "Brightens the map, removes fog and global shadows",
    Callback = function(enabled)
        if not enabled then restoreFullbright() end
    end,
})

-- Reapplied every frame because games often reset these values themselves
CameraConnection = RunService.RenderStepped:Connect(function()
    if Toggles.FovEnabled.Value then applyFov() end
    if Toggles.Fullbright.Value then applyFullbright() end
end)

-- ===== Bypass tab =====
local RED = "rgb(255,60,60)"
local function red(text)
    return string.format('<font color="%s">%s</font>', RED, text)
end

local BypassGroup = Tabs.Bypass:AddLeftGroupbox("Bypass")

-- ----- Anticheat Bypass (Adonis) -----
-- Hooks are installed once and gated by the toggle, so switching it off passes calls through unchanged.
local AdonisHooksInstalled = false
local AdonisHookedCount = 0

local function installAdonisHooks()
    if AdonisHooksInstalled then return true, AdonisHookedCount end
    if not (getgc and hookfunction and newcclosure and hookmetamethod and getnamecallmethod and checkcaller) then
        return false, "executor is missing getgc / hookfunction / newcclosure / hookmetamethod / getnamecallmethod / checkcaller"
    end

    local isOwnClosure = isexecutorclosure or function() return false end

    -- Unverified assumption: the Adonis client keeps a table with a function field named "Detected".
    local hooked = 0
    for _, obj in ipairs(getgc(true)) do
        if typeof(obj) == "table" then
            local detected = rawget(obj, "Detected")
            if typeof(detected) == "function" and not isOwnClosure(detected) then
                local original
                original = hookfunction(detected, newcclosure(function(...)
                    if Toggles.AnticheatBypass and Toggles.AnticheatBypass.Value then
                        return true
                    end
                    return original(...)
                end))
                hooked += 1
            end
        end
    end

    -- Drop Kick calls on the local player that did not come from this script.
    local oldNamecall
    oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
        if Toggles.AnticheatBypass and Toggles.AnticheatBypass.Value
            and self == LocalPlayer and getnamecallmethod() == "Kick" and not checkcaller() then
            return
        end
        return oldNamecall(self, ...)
    end))

    AdonisHooksInstalled = true
    AdonisHookedCount = hooked
    return true, hooked
end

BypassGroup:AddToggle("AnticheatBypass", {
    Text = red("Anticheat Bypass"),
    Default = false,
    Callback = function(enabled)
        if not enabled then return end
        local ok, success, info = pcall(installAdonisHooks)
        if not ok or not success then
            Toggles.AnticheatBypass:SetValue(false)
            Library:Notify({
                Title = "Anticheat Bypass",
                Description = "Failed: " .. tostring(ok and info or success),
                Time = 6,
            })
            return
        end
        Library:Notify({
            Title = "Anticheat Bypass",
            Description = (info > 0) and ("Hooked " .. info .. " Detected function(s)")
                or "No Detected function found: this game may not run Adonis, only the Kick block is active",
            Time = 5,
        })
    end,
})

-- ----- Bypass Closet QTE -----
-- One-shot and irreversible: once the remote is destroyed, disabling the toggle does nothing.
BypassGroup:AddToggle("BypassClosetQte", {
    Text = red("Bypass Closet QTE"),
    Default = false,
    Tooltip = "Destroys the ClosetQTEFailed remote so the server can no longer fire it. Irreversible until you rejoin.",
    Callback = function(enabled)
        if not enabled then return end

        local remotes = game.ReplicatedStorage:FindFirstChild("Remotes")
        local remote = remotes and remotes:FindFirstChild("ClosetQTEFailed")
        if not remote then
            Toggles.BypassClosetQte:SetValue(false)
            Library:Notify({
                Title = "Bypass Closet QTE",
                Description = "ReplicatedStorage.Remotes.ClosetQTEFailed not found (already destroyed or path is different)",
                Time = 6,
            })
            return
        end

        local ok, err = pcall(function() remote:Destroy() end)
        if not ok then
            Toggles.BypassClosetQte:SetValue(false)
            Library:Notify({ Title = "Bypass Closet QTE", Description = "Failed: " .. tostring(err), Time = 6 })
            return
        end

        Library:Notify({ Title = "Bypass Closet QTE", Description = "ClosetQTEFailed destroyed", Time = 4 })
    end,
})

-- ----- Anti Cold -----
-- One-shot and irreversible: once the remote is destroyed, disabling the toggle does nothing.
BypassGroup:AddToggle("AntiCold", {
    Text = red("Anti Cold"),
    Default = false,
    Tooltip = "credits to nullhub/zx_zf",
    Callback = function(enabled)
        if not enabled then return end

        local remote = game:GetService("ReplicatedStorage"):FindFirstChild("Remotes")
        remote = remote and remote:FindFirstChild("Frostbite")
        if not remote then
            Toggles.AntiCold:SetValue(false)
            Library:Notify({
                Title = "Anti Cold",
                Description = "ReplicatedStorage.Remotes.Frostbite not found (already destroyed or path is different)",
                Time = 6,
            })
            return
        end

        local ok, err = pcall(function() remote:Destroy() end)
        if not ok then
            Toggles.AntiCold:SetValue(false)
            Library:Notify({ Title = "Anti Cold", Description = "Failed: " .. tostring(err), Time = 6 })
            return
        end

        Library:Notify({ Title = "Anti Cold", Description = "Frostbite destroyed", Time = 4 })
    end,
})

-- ----- Infinite O2 -----
-- One-shot and irreversible: once the remote is destroyed, disabling the toggle does nothing.
BypassGroup:AddToggle("InfiniteO2", {
    Text = red("Infinite O2"),
    Default = false,
    Tooltip = "credits to nullhub/zx_zf",
    Callback = function(enabled)
        if not enabled then return end

        local remote = game:GetService("ReplicatedStorage"):FindFirstChild("Remotes")
        remote = remote and remote:FindFirstChild("Asphyxia")
        if not remote then
            Toggles.InfiniteO2:SetValue(false)
            Library:Notify({
                Title = "Infinite O2",
                Description = "ReplicatedStorage.Remotes.Asphyxia not found (already destroyed or path is different)",
                Time = 6,
            })
            return
        end

        local ok, err = pcall(function() remote:Destroy() end)
        if not ok then
            Toggles.InfiniteO2:SetValue(false)
            Library:Notify({ Title = "Infinite O2", Description = "Failed: " .. tostring(err), Time = 6 })
            return
        end

        Library:Notify({ Title = "Infinite O2", Description = "Asphyxia destroyed", Time = 4 })
    end,
})

-- ----- Velocity Manipulation (noclip, slow) -----
local OriginalCollide = {}   -- [BasePart] = original CanCollide
local VelocityConnection

local function restoreCollisions()
    for part, canCollide in pairs(OriginalCollide) do
        if part.Parent then part.CanCollide = canCollide end
    end
    table.clear(OriginalCollide)
end

local function velocityStop()
    if VelocityConnection then
        VelocityConnection:Disconnect()
        VelocityConnection = nil
    end
    restoreCollisions()
end

local function velocityStart()
    velocityStop()
    VelocityConnection = RunService.Stepped:Connect(function()
        local character = LocalPlayer.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if not (root and humanoid) or humanoid.Health <= 0 then return end

        for _, part in ipairs(character:GetDescendants()) do
            if part:IsA("BasePart") then
                if OriginalCollide[part] == nil then OriginalCollide[part] = part.CanCollide end
                part.CanCollide = false
            end
        end

        local speed = Options.VelocitySpeed.Value
        local move = humanoid.MoveDirection
        local vertical = 0
        if not UserInputService:GetFocusedTextBox() then
            if UserInputService:IsKeyDown(Enum.KeyCode.Space) then vertical += 1 end
            if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then vertical -= 1 end
        end
        root.AssemblyLinearVelocity = Vector3.new(move.X * speed, vertical * speed, move.Z * speed)
    end)
end

BypassGroup:AddToggle("VelocityManipulation", {
    Text = red("Velocity Manipulation"),
    Default = false,
    Tooltip = "Noclip at a capped speed. Space = up, Left Ctrl = down",
    Callback = function(enabled)
        if enabled then velocityStart() else velocityStop() end
    end,
})

BypassGroup:AddSlider("VelocitySpeed", {
    Text = "Max speed",
    Default = 6, Min = 1, Max = 16, Rounding = 1,
    Suffix = " st/s",
    Tooltip = "Uncalibrated: the game's detection threshold is unknown, lower is safer",
})

-- ===== Changelog tab =====
local ChangelogGroup = Tabs.Changelog:AddLeftGroupbox("Changelog")
for _, line in ipairs(CHANGELOG) do
    ChangelogGroup:AddLabel(line)
end

-- ===== UI Settings tab =====
local MenuGroup = Tabs.Settings:AddLeftGroupbox("Menu")

MenuGroup:AddToggle("KeybindMenuOpen", {
    Default = Library.KeybindFrame.Visible,
    Text = "Open keybind menu",
    Callback = function(value) Library.KeybindFrame.Visible = value end,
})
MenuGroup:AddToggle("ShowCustomCursor", {
    Text = "Custom cursor",
    Default = true,
    Callback = function(value) Library.ShowCustomCursor = value end,
})
MenuGroup:AddDivider()
MenuGroup:AddLabel("Menu bind"):AddKeyPicker("MenuKeybind", {
    Default = "RightShift", NoUI = true, Text = "Menu keybind",
})
MenuGroup:AddButton("Unload", function() Library:Unload() end)

Library.ToggleKeybind = Options.MenuKeybind

Library:OnUnload(function()
    speedhackStop()
    forceFovStop()
    larryStop()
    playerEspStop()
    if CameraConnection then CameraConnection:Disconnect() end
    restoreFov()
    restoreFullbright()
    velocityStop()
    -- Adonis hooks stay installed after unload; they pass calls through once the toggle no longer exists
    -- Bypass Closet QTE, Anti Cold and Infinite O2's effects (remotes destroyed) also persist after unload
end)

ThemeManager:SetLibrary(Library)
SaveManager:SetLibrary(Library)
SaveManager:IgnoreThemeSettings()
SaveManager:SetIgnoreIndexes({ "MenuKeybind" })
ThemeManager:SetFolder("67kTools")
SaveManager:SetFolder("67kTools/main")
SaveManager:BuildConfigSection(Tabs.Settings)
ThemeManager:ApplyToTab(Tabs.Settings)
SaveManager:LoadAutoloadConfig()c
