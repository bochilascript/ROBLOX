local Player = game.Players.LocalPlayer
function getSafeGuiParent()
    if gethui then
        local s, h = pcall(gethui)
        if s and h then return h end
    end
    local s, c = pcall(function() return game:GetService("CoreGui") end)
    if s and c then return c end
    return Player:FindFirstChild("PlayerGui") or Player:WaitForChild("PlayerGui", 5) or Player:WaitForChild("PlayerGui")
end
local PlayerGui = getSafeGuiParent()
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local LocalPlayer = Player
local player = Player
local func = function()
local fullbrightOn = false
local lightingConns = {}
local function setButtonActive() end
function toggleFullbright(state)
    if state == nil then
        fullbrightOn = not fullbrightOn
    else
        fullbrightOn = state
    end
    _G.FullbrightActive = fullbrightOn
    local Lighting = game:GetService("Lighting")
    if fullbrightOn then
        local function setFB()
            pcall(function()
                Lighting.Ambient = Color3.fromRGB(255, 255, 255)
                Lighting.OutdoorAmbient = Color3.fromRGB(255, 255, 255)
                Lighting.Brightness = 2
                Lighting.ClockTime = 12 
                Lighting.GlobalShadows = false
                Lighting.FogEnd = 999999
                Lighting.FogStart = 999999
                pcall(function() sethiddenproperty(Lighting, "Technology", 2) end)
            end)
        end
        setFB()
        table.insert(lightingConns, Lighting.Changed:Connect(setFB))
        
        task.spawn(function()
            while fullbrightOn do
                pcall(function()
                    for _, v in ipairs(Lighting:GetDescendants()) do
                        if v:IsA("PostEffect") or v:IsA("ColorCorrectionEffect") or v:IsA("BloomEffect") or v:IsA("BlurEffect") or v:IsA("SunRaysEffect") or v:IsA("DepthOfFieldEffect") then
                            pcall(function() v.Enabled = false end)
                        elseif v:IsA("Atmosphere") then
                            pcall(function() v.Density = 0 end)
                        elseif v:IsA("Clouds") then
                            pcall(function() v.Cover = 0; v.Density = 0 end)
                        end
                    end
                    for _, v in ipairs(workspace.Terrain:GetDescendants()) do
                        if v:IsA("PostEffect") then
                            pcall(function() v.Enabled = false end)
                        elseif v:IsA("Atmosphere") then
                            pcall(function() v.Density = 0 end)
                        elseif v:IsA("Clouds") then
                            pcall(function() v.Cover = 0; v.Density = 0 end)
                        end
                    end
                end)
                task.wait(2)
            end
        end)
        
        setButtonActive(FullbrightBtn, true)
    else
        for _, conn in ipairs(lightingConns) do
            if conn then conn:Disconnect() end
        end
        lightingConns = {}
        pcall(function()
            Lighting.Ambient = Color3.fromRGB(128, 128, 128)
            Lighting.OutdoorAmbient = Color3.fromRGB(128, 128, 128)
            Lighting.Brightness = 1
            Lighting.GlobalShadows = true
            Lighting.FogEnd = 100000
            Lighting.FogStart = 0
        end)
        setButtonActive(FullbrightBtn, false)
    end
end
MaxZoomBtn = nil
maxZoomActive = false
maxZoomConnection = nil
maxZoomPropConns = {}
maxZoomOrigCameraMode = nil
maxZoomExtraDist = 0
maxZoomWheelConn = nil
function toggleMaxZoom(state)
    if state == nil then maxZoomActive = not maxZoomActive else maxZoomActive = state end
    if MaxZoomBtn then
        setButtonActive(MaxZoomBtn, maxZoomActive)
    end
    if MiniMaxZoomBtn then
        MiniMaxZoomBtn.Text = maxZoomActive and "Max Zoom: ON" or "Max Zoom: OFF"
        MiniMaxZoomBtn.TextColor3 = maxZoomActive and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(255, 50, 50)
    end
    local function applyForceZoom()
        if not maxZoomActive then return end
        if Player.CameraMode ~= Enum.CameraMode.Classic then
            Player.CameraMode = Enum.CameraMode.Classic
        end
        if Player.CameraMinZoomDistance > 0.5 then
            Player.CameraMinZoomDistance = 0.5
        end
        if Player.CameraMaxZoomDistance ~= 100000 then
            Player.CameraMaxZoomDistance = 100000
        end
        if Player.DevCameraOcclusionMode ~= Enum.DevCameraOcclusionMode.Invisicam then
            Player.DevCameraOcclusionMode = Enum.DevCameraOcclusionMode.Invisicam
        end
        pcall(function()
            local sp = game:GetService("StarterPlayer")
            if sp.CameraMode ~= Enum.CameraMode.Classic then sp.CameraMode = Enum.CameraMode.Classic end
            if sp.CameraMaxZoomDistance ~= 100000 then sp.CameraMaxZoomDistance = 100000 end
        end)
        if maxZoomExtraDist > 0 then
            local cam = Workspace.CurrentCamera
            local char = Player.Character
            local head = char and (char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart"))
            if cam and head and (cam.CFrame.Position - head.Position).Magnitude < (maxZoomExtraDist + 15) then
                cam.CFrame = cam.CFrame * CFrame.new(0, 0, maxZoomExtraDist)
            end
        end
    end
    if maxZoomActive then
        maxZoomOrigCameraMode = Player.CameraMode
        maxZoomExtraDist = 0
        applyForceZoom()
        pcall(function() RunService:UnbindFromRenderStep("PIXECUTE_MaxZoomForce") end)
        RunService:BindToRenderStep("PIXECUTE_MaxZoomForce", Enum.RenderPriority.Camera.Value + 2, applyForceZoom)
        for _, c in ipairs(maxZoomPropConns) do pcall(function() c:Disconnect() end) end
        maxZoomPropConns = {
            Player:GetPropertyChangedSignal("CameraMaxZoomDistance"):Connect(applyForceZoom),
            Player:GetPropertyChangedSignal("CameraMode"):Connect(applyForceZoom),
            Player:GetPropertyChangedSignal("DevCameraOcclusionMode"):Connect(applyForceZoom)
        }
        if maxZoomWheelConn then pcall(function() maxZoomWheelConn:Disconnect() end) end
        maxZoomWheelConn = UserInputService.InputChanged:Connect(function(input, gp)
            if not maxZoomActive or gp then return end
            if input.UserInputType == Enum.UserInputType.MouseWheel then
                if input.Position.Z < 0 then
                    maxZoomExtraDist = math.max(0, maxZoomExtraDist + 4)
                elseif input.Position.Z > 0 then
                    maxZoomExtraDist = math.max(0, maxZoomExtraDist - 4)
                end
            end
        end)
    else
        pcall(function() RunService:UnbindFromRenderStep("PIXECUTE_MaxZoomForce") end)
        for _, c in ipairs(maxZoomPropConns) do pcall(function() c:Disconnect() end) end
        maxZoomPropConns = {}
        if maxZoomWheelConn then
            pcall(function() maxZoomWheelConn:Disconnect() end)
            maxZoomWheelConn = nil
        end
        maxZoomExtraDist = 0
        if maxZoomConnection then
            maxZoomConnection:Disconnect()
            maxZoomConnection = nil
        end
        if maxZoomOrigCameraMode then
            pcall(function() Player.CameraMode = maxZoomOrigCameraMode end)
            maxZoomOrigCameraMode = nil
        end
        Player.CameraMaxZoomDistance = 128
        Player.DevCameraOcclusionMode = Enum.DevCameraOcclusionMode.Zoom
    end
end
-- Shared helpers (toggleAntiLag & Hardware Monitor removed in clean-up)
speedTrailOn = true
local speedOn = false
local selendangPart = nil
local colors = {
	Color3.fromRGB(0, 0, 0),
	Color3.fromRGB(5, 5, 5)
}
function lerpColor(c1, c2, t)
	return Color3.new(
		c1.R + (c2.R - c1.R) * t,
		c1.G + (c2.G - c1.G) * t,
		c1.B + (c2.B - c1.B) * t
	)
end
function addSelendang(char)
	if selendangPart then
		selendangPart:Destroy()
		selendangPart = nil
	end
	for _, p in ipairs(char:GetDescendants()) do
		if p.Name == "SpeedTrailAtt" or p.Name == "SpeedTrailInst" then
			p:Destroy()
		end
	end
	local leftFoot = char:FindFirstChild("LeftFoot") or char:FindFirstChild("Left Leg")
	local rightFoot = char:FindFirstChild("RightFoot") or char:FindFirstChild("Right Leg")
	if not leftFoot or not rightFoot then return end
	selendangPart = Instance.new("Folder")
	selendangPart.Name = "SelendangPart"
	selendangPart.Parent = char
	local trails = {}
	for _, foot in ipairs({leftFoot, rightFoot}) do
		local attTop1 = Instance.new("Attachment")
		attTop1.Name = "SpeedTrailAtt"
		attTop1.Position = Vector3.new(0, 0.4, 0)
		attTop1.Parent = foot
		local attBottom1 = Instance.new("Attachment")
		attBottom1.Name = "SpeedTrailAtt"
		attBottom1.Position = Vector3.new(0, -0.4, 0)
		attBottom1.Parent = foot
		local newTrail1 = Instance.new("Trail")
		newTrail1.Name = "SpeedTrailInst"
		newTrail1.Attachment0 = attTop1
		newTrail1.Attachment1 = attBottom1
		newTrail1.Lifetime = 1.2
		newTrail1.MinLength = 0.05
		newTrail1.LightEmission = 0
		newTrail1.LightInfluence = 1
		newTrail1.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.1),
			NumberSequenceKeypoint.new(1, 1)
		})
		newTrail1.WidthScale = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1.0),
			NumberSequenceKeypoint.new(0.5, 0.5),
			NumberSequenceKeypoint.new(1, 0)
		})
		newTrail1.Parent = foot
		table.insert(trails, newTrail1)
		local attTop2 = Instance.new("Attachment")
		attTop2.Name = "SpeedTrailAtt"
		attTop2.Position = Vector3.new(0.4, 0, 0)
		attTop2.Parent = foot
		local attBottom2 = Instance.new("Attachment")
		attBottom2.Name = "SpeedTrailAtt"
		attBottom2.Position = Vector3.new(-0.4, 0, 0)
		attBottom2.Parent = foot
		local newTrail2 = Instance.new("Trail")
		newTrail2.Name = "SpeedTrailInst"
		newTrail2.Attachment0 = attTop2
		newTrail2.Attachment1 = attBottom2
		newTrail2.Lifetime = 1.2
		newTrail2.MinLength = 0.05
		newTrail2.LightEmission = 0
		newTrail2.LightInfluence = 1
		newTrail2.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.1),
			NumberSequenceKeypoint.new(1, 1)
		})
		newTrail2.WidthScale = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1.0),
			NumberSequenceKeypoint.new(0.5, 0.5),
			NumberSequenceKeypoint.new(1, 0)
		})
		newTrail2.Parent = foot
		table.insert(trails, newTrail2)
	end
	task.spawn(function()
		local step = 0
		while (speedOn or getgenv().SpeedBoostActive) and selendangPart and selendangPart.Parent do
			local idx1 = math.floor(step) % #colors + 1
			local idx2 = (idx1 % #colors) + 1
			local t = step % 1
			local col = lerpColor(colors[idx1], colors[idx2], t)
			for _, tr in ipairs(trails) do
				if tr and tr.Parent then
					tr.Color = ColorSequence.new(col)
				end
			end
			step += 0.02
			task.wait(0.03)
		end
	end)
end
function removeSelendang()
	if selendangPart then
		selendangPart:Destroy()
		selendangPart = nil
	end
	local char = Player.Character
	if char then
		for _, p in ipairs(char:GetDescendants()) do
			if p.Name == "SpeedTrailAtt" or p.Name == "SpeedTrailInst" then
				pcall(function() p:Destroy() end)
			end
		end
	end
end

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed or UserInputService:GetFocusedTextBox() then return end
	if input.KeyCode == Enum.KeyCode.Equals then
		speedTrailOn = not speedTrailOn
		if speedTrailOn then
			if getgenv().SpeedBoostActive and Player.Character then
				addSelendang(Player.Character)
			end
		else
			removeSelendang()
		end
	end
end)

Player.CharacterAdded:Connect(function(char)
	task.wait(0.5)
	if getgenv().SpeedBoostActive and speedTrailOn then
		addSelendang(char)
	end
end)

local CursorGui = Instance.new("ScreenGui")
CursorGui.Name = "VD_CursorGui"
CursorGui.DisplayOrder = 2147483647
CursorGui.ResetOnSpawn = false
CursorGui.IgnoreGuiInset = true
CursorGui.Parent = (typeof(gethui) == "function" and gethui()) or game:GetService("CoreGui") or PlayerGui

local ExternalCursor = Instance.new("ImageLabel")
ExternalCursor.Name = "ExternalCursor"
ExternalCursor.Size = UDim2.new(0, 24, 0, 24)
ExternalCursor.AnchorPoint = Vector2.new(0.5, 0.5)
ExternalCursor.BackgroundTransparency = 1
ExternalCursor.Image = "rbxasset://Textures/Cursors/KeyboardMouse/ArrowFarCursor.png"
ExternalCursor.Visible = false
ExternalCursor.ZIndex = 999999
ExternalCursor.Parent = CursorGui

local MasterModalFix = Instance.new("TextButton")
MasterModalFix.Name = "MasterModalFix"
MasterModalFix.Size = UDim2.new(0, 0, 0, 0)
MasterModalFix.BackgroundTransparency = 1
MasterModalFix.Text = ""
MasterModalFix.Parent = CursorGui

local lastExternalCursorVis = false
local cursorRenderConn
cursorRenderConn = RunService.RenderStepped:Connect(function()
	local isMainGuiVisible = false
	local coreGui = game:GetService("CoreGui")
	local playerGui = Player and Player:FindFirstChildOfClass("PlayerGui")
	local violenceGui = coreGui:FindFirstChild("PXViolenceDistrict") or (playerGui and playerGui:FindFirstChild("PXViolenceDistrict"))
	if not violenceGui and gethui then
		pcall(function() violenceGui = gethui():FindFirstChild("PXViolenceDistrict") end)
	end
	if violenceGui and violenceGui:IsA("ScreenGui") and violenceGui.Enabled then
		local vMain = violenceGui:FindFirstChild("MainFrame")
		local vBody = vMain and vMain:FindFirstChild("Body")
		if vMain and vMain.Visible and vBody and vBody.Visible then
			isMainGuiVisible = true
		end
	end
	ExternalCursor.Visible = isMainGuiVisible
	MasterModalFix.Modal = isMainGuiVisible
	if isMainGuiVisible then
		local pos = UserInputService:GetMouseLocation()
		ExternalCursor.Position = UDim2.fromOffset(pos.X, pos.Y)
	end
	if isMainGuiVisible ~= lastExternalCursorVis then
		lastExternalCursorVis = isMainGuiVisible
		UserInputService.MouseIconEnabled = not isMainGuiVisible
	end
end)

local errorCachePixecute = {}
local function LogPixecuteError(category, msg)
    local errKey = tostring(category) .. "_" .. tostring(msg)
    local now = os.time()
    if errorCachePixecute[errKey] and now - errorCachePixecute[errKey] < 5 then return end
    errorCachePixecute[errKey] = now
    
    pcall(function()
        if not isfolder("PIXECUTE_CONFIG") then makefolder("PIXECUTE_CONFIG") end
        local timeStr = os.date and os.date("[%X] ") or ""
        local logStr = timeStr .. "[" .. tostring(category) .. "] " .. tostring(msg) .. "\n"
        if type(appendfile) == "function" then
            appendfile("PIXECUTE_CONFIG/PIXECUTE_ERRORS.txt", logStr)
        else
            local existing = ""
            if isfile("PIXECUTE_CONFIG/PIXECUTE_ERRORS.txt") then existing = readfile("PIXECUTE_CONFIG/PIXECUTE_ERRORS.txt") end
            writefile("PIXECUTE_CONFIG/PIXECUTE_ERRORS.txt", existing .. logStr)
        end
    end)
end

local function LogVDError(featureName, errorMsg)
    local universeId = game.GameId
    local placeId = game.PlaceId
    if placeId ~= 6739698191 and universeId ~= 93978595733734 and placeId ~= 93978595733734 then return end
    LogPixecuteError("VD", featureName .. ": " .. tostring(errorMsg))
end

pcall(function()
    game:GetService("GuiService").ErrorMessageChanged:Connect(function(msg)
        if msg and msg ~= "" then
            LogPixecuteError("Kick/Disconnect", msg)
        end
    end)
    
    game:GetService("LogService").MessageOut:Connect(function(message, messageType)
        if messageType == Enum.MessageType.MessageError then
            LogPixecuteError("GameError", message)
        end
    end)
    
    game:GetService("ScriptContext").Error:Connect(function(message, trace, scriptInfo)
        if scriptInfo == nil then
            LogPixecuteError("ScriptError", tostring(message) .. " | Trace: " .. tostring(trace))
        else
            LogPixecuteError("GameError", "Script: " .. tostring(scriptInfo.Name) .. " | " .. tostring(message) .. " | Trace: " .. tostring(trace))
        end
    end)
end)

LogVDError("System", "Script Injected Successfully")
LogVDError("EnvCheck", "hookfunction: " .. tostring(typeof(hookfunction) == "function" and "Supported" or "Nil"))
LogVDError("EnvCheck", "hookmetamethod: " .. tostring(typeof(hookmetamethod) == "function" and "Supported" or "Nil"))
LogVDError("EnvCheck", "getrawmetatable: " .. tostring(typeof(getrawmetatable) == "function" and "Supported" or "Nil"))
LogVDError("EnvCheck", "setreadonly: " .. tostring(typeof(setreadonly) == "function" and "Supported" or "Nil"))
LogVDError("EnvCheck", "make_writeable: " .. tostring(typeof(make_writeable) == "function" and "Supported" or "Nil"))
LogVDError("EnvCheck", "checkcaller: " .. tostring(typeof(checkcaller) == "function" and "Supported" or "Nil"))


local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer

local function getSafeParent()
    if gethui then return gethui() end
    local ok, cg = pcall(function() return CoreGui end)
    if ok and cg then return cg end
    return LocalPlayer:WaitForChild("PlayerGui")
end

local GuiParent = getSafeParent()

if GuiParent:FindFirstChild("PXViolenceDistrict") then
    GuiParent:FindFirstChild("PXViolenceDistrict"):Destroy()
end
if GuiParent:FindFirstChild("VD_ESP") then
    GuiParent:FindFirstChild("VD_ESP"):Destroy()
end
if GuiParent:FindFirstChild("VD_FPS") then
    GuiParent:FindFirstChild("VD_FPS"):Destroy()
end

local function getRoot(char)
    return char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Head"))
end

local VDThemePresets = {
    NovaPay = {
        Corner = 10,
        Dark = {
            Background  = Color3.fromRGB(10, 15, 26),
            Surface     = Color3.fromRGB(15, 23, 40),
            SurfaceAlt  = Color3.fromRGB(20, 30, 50),
            Accent      = Color3.fromRGB(59, 130, 246),
            AccentDim   = Color3.fromRGB(37, 99, 235),
            Text        = Color3.fromRGB(230, 238, 250),
            TextDim     = Color3.fromRGB(148, 163, 184),
            ToggleOff   = Color3.fromRGB(35, 48, 72),
            Border      = Color3.fromRGB(59, 130, 246),
            Section     = Color3.fromRGB(96, 165, 250),
            ScrollBar   = Color3.fromRGB(96, 165, 250),
            NotifBg     = Color3.fromRGB(15, 23, 40),
        },
        Light = {
            Background  = Color3.fromRGB(240, 245, 252),
            Surface     = Color3.fromRGB(255, 255, 255),
            SurfaceAlt  = Color3.fromRGB(228, 236, 248),
            Accent      = Color3.fromRGB(37, 99, 235),
            AccentDim   = Color3.fromRGB(29, 78, 216),
            Text        = Color3.fromRGB(15, 23, 42),
            TextDim     = Color3.fromRGB(71, 85, 105),
            ToggleOff   = Color3.fromRGB(195, 208, 226),
            Border      = Color3.fromRGB(37, 99, 235),
            Section     = Color3.fromRGB(37, 99, 235),
            ScrollBar   = Color3.fromRGB(59, 130, 246),
            NotifBg     = Color3.fromRGB(255, 255, 255),
        },
    },
    Luminary = {
        Corner = 10,
        Dark = {
            Background  = Color3.fromRGB(13, 13, 16),
            Surface     = Color3.fromRGB(21, 21, 26),
            SurfaceAlt  = Color3.fromRGB(29, 29, 35),
            Accent      = Color3.fromRGB(203, 213, 225),
            AccentDim   = Color3.fromRGB(148, 163, 184),
            Text        = Color3.fromRGB(244, 244, 245),
            TextDim     = Color3.fromRGB(140, 140, 152),
            ToggleOff   = Color3.fromRGB(48, 48, 56),
            Border      = Color3.fromRGB(160, 160, 172),
            Section     = Color3.fromRGB(203, 213, 225),
            ScrollBar   = Color3.fromRGB(203, 213, 225),
            NotifBg     = Color3.fromRGB(21, 21, 26),
        },
        Light = {
            Background  = Color3.fromRGB(246, 246, 248),
            Surface     = Color3.fromRGB(255, 255, 255),
            SurfaceAlt  = Color3.fromRGB(235, 235, 240),
            Accent      = Color3.fromRGB(39, 39, 46),
            AccentDim   = Color3.fromRGB(82, 82, 91),
            Text        = Color3.fromRGB(18, 18, 22),
            TextDim     = Color3.fromRGB(100, 100, 112),
            ToggleOff   = Color3.fromRGB(205, 205, 214),
            Border      = Color3.fromRGB(82, 82, 91),
            Section     = Color3.fromRGB(39, 39, 46),
            ScrollBar   = Color3.fromRGB(113, 113, 122),
            NotifBg     = Color3.fromRGB(255, 255, 255),
        },
    },
    Axis = {
        Corner = 0,
        Dark = {
            Background  = Color3.fromRGB(8, 8, 8),
            Surface     = Color3.fromRGB(18, 18, 18),
            SurfaceAlt  = Color3.fromRGB(28, 28, 28),
            Accent      = Color3.fromRGB(255, 61, 0),
            AccentDim   = Color3.fromRGB(200, 45, 0),
            Text        = Color3.fromRGB(255, 255, 255),
            TextDim     = Color3.fromRGB(190, 190, 190),
            ToggleOff   = Color3.fromRGB(60, 60, 60),
            Border      = Color3.fromRGB(255, 255, 255),
            Section     = Color3.fromRGB(255, 61, 0),
            ScrollBar   = Color3.fromRGB(255, 61, 0),
            NotifBg     = Color3.fromRGB(18, 18, 18),
        },
        Light = {
            Background  = Color3.fromRGB(244, 244, 240),
            Surface     = Color3.fromRGB(255, 255, 255),
            SurfaceAlt  = Color3.fromRGB(233, 233, 226),
            Accent      = Color3.fromRGB(255, 61, 0),
            AccentDim   = Color3.fromRGB(200, 45, 0),
            Text        = Color3.fromRGB(0, 0, 0),
            TextDim     = Color3.fromRGB(60, 60, 56),
            ToggleOff   = Color3.fromRGB(190, 190, 182),
            Border      = Color3.fromRGB(0, 0, 0),
            Section     = Color3.fromRGB(255, 61, 0),
            ScrollBar   = Color3.fromRGB(0, 0, 0),
            NotifBg     = Color3.fromRGB(255, 255, 255),
        },
    },
}

local currentVDThemeName = "NovaPay"
local currentVDThemeMode = "Dark"
local vdThemeFilePath = "VIOLENCE_CONFIG/ui_theme.json"

local function loadSavedVDTheme()
    pcall(function()
        if isfile and isfile(vdThemeFilePath) and readfile then
            local ok, data = pcall(function()
                return game:GetService("HttpService"):JSONDecode(readfile(vdThemeFilePath))
            end)
            if ok and type(data) == "table" then
                if data.theme and VDThemePresets[data.theme] then currentVDThemeName = data.theme end
                if data.mode == "Dark" or data.mode == "Light" then currentVDThemeMode = data.mode end
            end
        end
    end)
end
loadSavedVDTheme()

local Theme = {}
do
    local pal = VDThemePresets[currentVDThemeName][currentVDThemeMode]
    for k, v in pairs(pal) do Theme[k] = v end
end

local UICommunicationEvent = Instance.new("BindableEvent")

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "PXViolenceDistrict"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.DisplayOrder = 100
ScreenGui.Parent = GuiParent

local NotifContainer = Instance.new("Frame", ScreenGui)
NotifContainer.Name = "Notifications"
NotifContainer.Size = UDim2.new(0, 260, 1, 0)
NotifContainer.Position = UDim2.new(1, -270, 0, 10)
NotifContainer.BackgroundTransparency = 1
NotifContainer.BorderSizePixel = 0

local NotifLayout = Instance.new("UIListLayout", NotifContainer)
NotifLayout.Padding = UDim.new(0, 6)
NotifLayout.SortOrder = Enum.SortOrder.LayoutOrder
NotifLayout.VerticalAlignment = Enum.VerticalAlignment.Top

local function Notify(title, message, duration)
    duration = duration or 3

    pcall(function()
        game:GetService("StarterGui"):SetCore("ChatMakeSystemMessage", {
            Text = "[VD] " .. tostring(title) .. ": " .. tostring(message),
            Color = Color3.fromRGB(255, 170, 0),
            Font = Enum.Font.SourceSansBold,
            TextSize = 16
        })
    end)

    local frame = Instance.new("Frame", NotifContainer)
    frame.Size = UDim2.new(1, 0, 0, 0)
    frame.BackgroundColor3 = Theme.NotifBg
    frame.BackgroundTransparency = 0.1
    frame.BorderSizePixel = 0
    frame.ClipsDescendants = true
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)

    local stroke = Instance.new("UIStroke", frame)
    stroke.Color = Theme.Accent
    stroke.Thickness = 1
    stroke.Transparency = 0.3

    local bar = Instance.new("Frame", frame)
    bar.Size = UDim2.new(0, 3, 1, 0)
    bar.BackgroundColor3 = Theme.Accent
    bar.BorderSizePixel = 0

    local titleLabel = Instance.new("TextLabel", frame)
    titleLabel.Size = UDim2.new(1, -16, 0, 16)
    titleLabel.Position = UDim2.new(0, 10, 0, 6)
    titleLabel.BackgroundTransparency = 1
    titleLabel.Text = title
    titleLabel.TextColor3 = Theme.Accent
    titleLabel.Font = Enum.Font.GothamBold
    titleLabel.TextSize = 13
    titleLabel.TextStrokeTransparency = 0.8
    titleLabel.TextXAlignment = Enum.TextXAlignment.Left

    local msgLabel = Instance.new("TextLabel", frame)
    msgLabel.Size = UDim2.new(1, -16, 0, 16)
    msgLabel.Position = UDim2.new(0, 10, 0, 22)
    msgLabel.BackgroundTransparency = 1
    msgLabel.Text = message
    msgLabel.TextColor3 = Theme.Text
    msgLabel.Font = Enum.Font.GothamMedium
    msgLabel.TextSize = 12
    msgLabel.TextStrokeTransparency = 0.9
    msgLabel.TextXAlignment = Enum.TextXAlignment.Left
    msgLabel.TextWrapped = true

    TweenService:Create(frame, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        Size = UDim2.new(1, 0, 0, 48)
    }):Play()

    task.delay(duration, function()
        local tw = TweenService:Create(frame, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
            Size = UDim2.new(1, 0, 0, 0),
            BackgroundTransparency = 1
        })
        tw:Play()
        tw.Completed:Connect(function() frame:Destroy() end)
    end)
end

local function LogExploit(msg)
    pcall(function() print(msg) end)
    pcall(function()
        if printconsole then
            printconsole(msg)
        elseif rconsoleprint then
            rconsoleprint(msg .. "\n")
        end
    end)
end

local autoAttackToggleObj = nil
local brutalAttackToggleObj = nil
local oneHitAttackToggleObj = nil
local killAllToggleObj = nil

UICommunicationEvent.Event:Connect(function(action, ...)
    local args = {...}
    if action == "SetAutoAttackState" then
        local state, silent = args[1], args[2]
        if autoAttackToggleObj then
            autoAttackToggleObj.SetState(state, silent)
        end
    elseif action == "SetBrutalAttackState" then
        local state, silent = args[1], args[2]
        if brutalAttackToggleObj then
            brutalAttackToggleObj.SetState(state, silent)
        end
    elseif action == "SetOneHitAttackState" then
        local state, silent = args[1], args[2]
        if oneHitAttackToggleObj then
            oneHitAttackToggleObj.SetState(state, silent)
        end
    elseif action == "SetKillAllState" then
        local state, silent = args[1], args[2]
        if killAllToggleObj then
            killAllToggleObj.SetState(state, silent)
        end
    elseif action == "ShowNotification" then
        local title, msg, duration = args[1], args[2], args[3]
        Notify(title, msg, duration)
    end
end)

local WINDOW_WIDTH = 500
local WINDOW_HEIGHT = 326
local HEADER_HEIGHT = 32
local FOOTER_HEIGHT = 26
local LEFT_PANEL_WIDTH = 140

local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.new(0, WINDOW_WIDTH, 0, WINDOW_HEIGHT)
MainFrame.Position = UDim2.new(0.5, -(WINDOW_WIDTH / 2), 0.5, -(WINDOW_HEIGHT / 2))
MainFrame.BackgroundColor3 = Theme.Background
MainFrame.BackgroundTransparency = 0.05
MainFrame.BorderSizePixel = 0
MainFrame.Active = true
MainFrame.ClipsDescendants = true
MainFrame.Parent = ScreenGui

local ModalFix = Instance.new("TextButton")
ModalFix.Name = "ModalFix"
ModalFix.Size = UDim2.new(0, 0, 0, 0)
ModalFix.BackgroundTransparency = 1
ModalFix.Text = ""
ModalFix.Modal = true
ModalFix.Parent = MainFrame

Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 12)
local mainStroke = Instance.new("UIStroke", MainFrame)
mainStroke.Color = Theme.Border
mainStroke.Thickness = 2

local glass = Instance.new("Frame", MainFrame)
glass.Size = UDim2.new(1, 0, 1, 0)
glass.BackgroundColor3 = Color3.fromRGB(0, 80, 255)
glass.BackgroundTransparency = 0.97
glass.BorderSizePixel = 0
Instance.new("UICorner", glass).CornerRadius = UDim.new(0, 12)

local Header = Instance.new("Frame", MainFrame)
Header.Name = "Header"
Header.Size = UDim2.new(1, 0, 0, HEADER_HEIGHT)
Header.BackgroundColor3 = Theme.Surface
Header.BorderSizePixel = 0
Instance.new("UICorner", Header).CornerRadius = UDim.new(0, 12)

local hFix = Instance.new("Frame", Header)
hFix.Size = UDim2.new(1, 0, 0, 8)
hFix.Position = UDim2.new(0, 0, 1, -8)
hFix.BackgroundColor3 = Theme.Surface
hFix.BorderSizePixel = 0

local Title = Instance.new("TextLabel", Header)
Title.Size = UDim2.new(1, -100, 1, 0)
Title.Position = UDim2.new(0, 12, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "PIXECUTE VIOLENCE DISTRICT"
Title.TextColor3 = Theme.Text
Title.Font = Enum.Font.GothamBold
Title.TextSize = 12
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.TextStrokeTransparency = 0.85

do
    local dragging, dragInput, dragStart, startPos
    Header.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = MainFrame.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    Header.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if input == dragInput and dragging then
            local delta = input.Position - dragStart
            MainFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end)
end

local RefreshBtn = Instance.new("TextButton", Header)
RefreshBtn.Size = UDim2.new(0, 20, 0, 20)
RefreshBtn.Position = UDim2.new(1, -50, 0.5, -10)
RefreshBtn.BackgroundColor3 = Color3.fromRGB(50, 100, 200)
RefreshBtn.Text = "R"
RefreshBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
RefreshBtn.Font = Enum.Font.GothamBold
RefreshBtn.TextSize = 12
Instance.new("UICorner", RefreshBtn).CornerRadius = UDim.new(0, 5)
Instance.new("UIStroke", RefreshBtn).Color = Theme.Border

local CloseBtn = Instance.new("TextButton", Header)
CloseBtn.Size = UDim2.new(0, 20, 0, 20)
CloseBtn.Position = UDim2.new(1, -26, 0.5, -10)
CloseBtn.BackgroundColor3 = Color3.fromRGB(180, 40, 40)
CloseBtn.Text = "X"
CloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.TextSize = 12
Instance.new("UICorner", CloseBtn).CornerRadius = UDim.new(0, 5)
Instance.new("UIStroke", CloseBtn).Color = Theme.Border
local BodyFrame = Instance.new("Frame", MainFrame)
BodyFrame.Name = "Body"
BodyFrame.Size = UDim2.new(1, 0, 1, -HEADER_HEIGHT - FOOTER_HEIGHT)
BodyFrame.Position = UDim2.new(0, 0, 0, HEADER_HEIGHT)
BodyFrame.BackgroundTransparency = 1
BodyFrame.BorderSizePixel = 0

local LeftPanel = Instance.new("Frame", BodyFrame)
LeftPanel.Name = "LeftPanel"
LeftPanel.Size = UDim2.new(0, LEFT_PANEL_WIDTH, 1, 0)
LeftPanel.Position = UDim2.new(0, 0, 0, 0)
LeftPanel.BackgroundColor3 = Theme.Surface
LeftPanel.BackgroundTransparency = 0.3
LeftPanel.BorderSizePixel = 0

local leftDivider = Instance.new("Frame", LeftPanel)
leftDivider.Size = UDim2.new(0, 1, 1, 0)
leftDivider.Position = UDim2.new(1, 0, 0, 0)
leftDivider.BackgroundColor3 = Theme.Accent
leftDivider.BackgroundTransparency = 0.5
leftDivider.BorderSizePixel = 0

local CategoryScroll = Instance.new("ScrollingFrame", LeftPanel)
CategoryScroll.Name = "CategoryScroll"
CategoryScroll.Size = UDim2.new(1, -4, 1, -4)
CategoryScroll.Position = UDim2.new(0, 2, 0, 2)
CategoryScroll.BackgroundTransparency = 1
CategoryScroll.ScrollBarThickness = 2
CategoryScroll.ScrollBarImageColor3 = Theme.ScrollBar
CategoryScroll.ScrollBarImageTransparency = 0.7
CategoryScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
CategoryScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
CategoryScroll.BorderSizePixel = 0

local catLayout = Instance.new("UIListLayout", CategoryScroll)
catLayout.Padding = UDim.new(0, 2)
catLayout.SortOrder = Enum.SortOrder.LayoutOrder

local catPadding = Instance.new("UIPadding", CategoryScroll)
catPadding.PaddingTop = UDim.new(0, 4)
catPadding.PaddingLeft = UDim.new(0, 4)
catPadding.PaddingRight = UDim.new(0, 4)

local RightPanel = Instance.new("Frame", BodyFrame)
RightPanel.Name = "RightPanel"
RightPanel.Size = UDim2.new(1, -LEFT_PANEL_WIDTH, 1, 0)
RightPanel.Position = UDim2.new(0, LEFT_PANEL_WIDTH, 0, 0)
RightPanel.BackgroundTransparency = 1
RightPanel.BorderSizePixel = 0

local Content = Instance.new("ScrollingFrame", RightPanel)
Content.Name = "Content"
Content.Size = UDim2.new(1, -12, 1, -8)
Content.Position = UDim2.new(0, 6, 0, 4)
Content.BackgroundTransparency = 1
Content.ScrollBarThickness = 3
Content.ScrollBarImageColor3 = Theme.ScrollBar
Content.ScrollBarImageTransparency = 0.5
Content.AutomaticCanvasSize = Enum.AutomaticSize.Y
Content.CanvasSize = UDim2.new(0, 0, 0, 0)
Content.BorderSizePixel = 0

local ContentLayout = Instance.new("UIListLayout", Content)
ContentLayout.Padding = UDim.new(0, 4)
ContentLayout.SortOrder = Enum.SortOrder.LayoutOrder


local currentCategory = nil
local categoryButtons = {}
local categoryItems = {} 
local activeCategoryName = nil 

local categories = {
    { name = "ESP", order = 1 },
    { name = "Auto Features", order = 2 },
    { name = "Visual", order = 3 },
    { name = "Survivor", order = 4 },
    { name = "Killer", order = 5 },
    { name = "Teleport", order = 6 },
    { name = "Settings", order = 7 },
    { name = "Contributors", order = 8 },
}

local function setCategory(catName)
    currentCategory = catName
    for name, btn in pairs(categoryButtons) do
        if name == catName then
            TweenService:Create(btn, TweenInfo.new(0.15), {
                BackgroundColor3 = Theme.Accent,
                BackgroundTransparency = 0.1
            }):Play()
            btn.TextColor3 = Color3.fromRGB(255, 255, 255)
        else
            TweenService:Create(btn, TweenInfo.new(0.15), {
                BackgroundColor3 = Theme.SurfaceAlt,
                BackgroundTransparency = 0.5
            }):Play()
            btn.TextColor3 = Theme.TextDim
        end
    end
    for name, items in pairs(categoryItems) do
        local show = (name == catName)
        for _, item in ipairs(items) do
            item.Visible = show
        end
    end
end

for i, cat in ipairs(categories) do
    local btn = Instance.new("TextButton", CategoryScroll)
    btn.Name = "Cat_" .. cat.name
    btn.Size = UDim2.new(1, -4, 0, 28)
    btn.BackgroundColor3 = Theme.SurfaceAlt
    btn.BackgroundTransparency = 0.5
    btn.Text = cat.name
    btn.TextColor3 = Theme.TextDim
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 11
    btn.TextXAlignment = Enum.TextXAlignment.Center
    btn.BorderSizePixel = 0
    btn.LayoutOrder = cat.order
    btn.AutoButtonColor = false
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)

    categoryButtons[cat.name] = btn
    categoryItems[cat.name] = {}

    btn.MouseButton1Click:Connect(function()
        setCategory(cat.name)
    end)

    btn.MouseEnter:Connect(function()
        if currentCategory ~= cat.name then
            TweenService:Create(btn, TweenInfo.new(0.1), {BackgroundTransparency = 0.2}):Play()
        end
    end)
    btn.MouseLeave:Connect(function()
        if currentCategory ~= cat.name then
            TweenService:Create(btn, TweenInfo.new(0.1), {BackgroundTransparency = 0.5}):Play()
        end
    end)
end


local minimized = false
local fullSize = UDim2.new(0, WINDOW_WIDTH, 0, WINDOW_HEIGHT)
local minSize = UDim2.new(0, WINDOW_WIDTH, 0, HEADER_HEIGHT)

local applyVDResizeTheme
do
    local Footer = Instance.new("Frame", MainFrame)
    Footer.Name = "Footer"
    Footer.Size = UDim2.new(1, 0, 0, FOOTER_HEIGHT)
    Footer.Position = UDim2.new(0, 0, 1, -FOOTER_HEIGHT)
    Footer.BackgroundColor3 = Theme.Surface
    Footer.BorderSizePixel = 0
    Footer.Active = true
    Footer.ZIndex = 90
    local footerCorner = Instance.new("UICorner", Footer)
    footerCorner.CornerRadius = UDim.new(0, 12)

    local fFix = Instance.new("Frame", Footer)
    fFix.Name = "FooterTopFix"
    fFix.Size = UDim2.new(1, 0, 0, 12)
    fFix.Position = UDim2.new(0, 0, 0, 0)
    fFix.BackgroundColor3 = Theme.Surface
    fFix.BorderSizePixel = 0
    fFix.ZIndex = 90

    local footerDivider = Instance.new("Frame", Footer)
    footerDivider.Name = "FooterDivider"
    footerDivider.Size = UDim2.new(1, 0, 0, 1)
    footerDivider.Position = UDim2.new(0, 0, 0, 0)
    footerDivider.BackgroundColor3 = Theme.Accent
    footerDivider.BackgroundTransparency = 0.5
    footerDivider.BorderSizePixel = 0
    footerDivider.ZIndex = 91

    local footerStatus = Instance.new("TextLabel", Footer)
    footerStatus.Name = "FooterStatus"
    footerStatus.Size = UDim2.new(1, -36, 1, 0)
    footerStatus.Position = UDim2.new(0, 10, 0, 0)
    footerStatus.BackgroundTransparency = 1
    footerStatus.Font = Enum.Font.Gotham
    footerStatus.TextSize = 10
    footerStatus.TextColor3 = Theme.TextDim
    footerStatus.TextXAlignment = Enum.TextXAlignment.Left
    footerStatus.Text = string.format("%dx%d  •  [: Hide UI  •  ]: Hide Logo  •  2x Resize: Reset", WINDOW_WIDTH, WINDOW_HEIGHT)
    footerStatus.ZIndex = 92

    local DEFAULT_W, DEFAULT_H = WINDOW_WIDTH, WINDOW_HEIGHT

    local VDResizeHandle = Instance.new("TextButton")
    VDResizeHandle.Name = "VDResizeHandle"
    VDResizeHandle.Text = ""
    VDResizeHandle.AutoButtonColor = false
    VDResizeHandle.Active = true
    VDResizeHandle.Selectable = false
    VDResizeHandle.AnchorPoint = Vector2.new(1, 0.5)
    VDResizeHandle.Size = UDim2.new(0, 20, 0, 20)
    VDResizeHandle.Position = UDim2.new(1, -6, 0.5, 0)
    VDResizeHandle.BackgroundTransparency = 0
    VDResizeHandle.BackgroundColor3 = Theme.SurfaceAlt
    VDResizeHandle.BorderSizePixel = 0
    VDResizeHandle.ZIndex = 100
    VDResizeHandle.Parent = Footer

    local vdRhCorner = Instance.new("UICorner")
    vdRhCorner.CornerRadius = UDim.new(0, 5)
    vdRhCorner.Parent = VDResizeHandle

    local vdRhStroke = Instance.new("UIStroke")
    vdRhStroke.Color = Theme.Border
    vdRhStroke.Thickness = 1
    vdRhStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    vdRhStroke.Parent = VDResizeHandle

    local vdGripLines = {}
    local vdGripSpecs = {
        { size = UDim2.new(0, 12, 0, 2), pos = UDim2.new(0.5, -2, 0.5, -2) },
        { size = UDim2.new(0, 8, 0, 2),  pos = UDim2.new(0.5, 1, 0.5, 1) },
        { size = UDim2.new(0, 4, 0, 2),  pos = UDim2.new(0.5, 4, 0.5, 4) },
    }
    for _, spec in ipairs(vdGripSpecs) do
        local line = Instance.new("Frame")
        line.Size = spec.size
        line.Position = spec.pos
        line.AnchorPoint = Vector2.new(0.5, 0.5)
        line.Rotation = -45
        line.BackgroundColor3 = Theme.TextDim
        line.BorderSizePixel = 0
        line.Active = false
        line.ZIndex = 101
        line.Parent = VDResizeHandle
        table.insert(vdGripLines, line)
    end

    local vdResizing = false
    local vdHoveringResize = false
    local vdResizeStartMouse = nil
    local vdResizeStartSize = nil
    local vdRsConnection = nil
    local vdEndConnection = nil

    local function updateVDResizeVisual()
        local isHot = vdResizing or vdHoveringResize
        VDResizeHandle.BackgroundColor3 = isHot and Theme.Accent or Theme.SurfaceAlt
        vdRhStroke.Color = isHot and Theme.Accent or Theme.Border
        local gripCol = isHot and Color3.fromRGB(255, 255, 255) or Theme.TextDim
        if isHot and currentVDThemeName == "Luminary" and currentVDThemeMode == "Dark" then
            gripCol = Theme.Background
        end
        for _, line in ipairs(vdGripLines) do
            line.BackgroundColor3 = gripCol
        end
    end

    function applyVDResizeTheme(cornerPx)
        Footer.BackgroundColor3 = Theme.Surface
        fFix.BackgroundColor3 = Theme.Surface
        footerCorner.CornerRadius = UDim.new(0, cornerPx == 0 and 0 or 12)
        footerDivider.BackgroundColor3 = Theme.Accent
        footerStatus.TextColor3 = Theme.TextDim
        vdRhCorner.CornerRadius = UDim.new(0, cornerPx == 0 and 0 or 5)
        updateVDResizeVisual()
    end

    local function updateFooterSizeText()
        footerStatus.Text = string.format("%dx%d  •  [: Hide UI  •  ]: Hide Logo  •  2x Resize: Reset", WINDOW_WIDTH, WINDOW_HEIGHT)
    end

    local function stopVDResize()
        vdResizing = false
        if vdRsConnection then vdRsConnection:Disconnect() vdRsConnection = nil end
        if vdEndConnection then vdEndConnection:Disconnect() vdEndConnection = nil end
        updateVDResizeVisual()
    end

    VDResizeHandle.MouseEnter:Connect(function()
        vdHoveringResize = true
        updateVDResizeVisual()
    end)

    VDResizeHandle.MouseLeave:Connect(function()
        vdHoveringResize = false
        updateVDResizeVisual()
    end)

    local lastResizeClick = 0
    VDResizeHandle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            local now = tick()
            if now - lastResizeClick < 0.3 then
                lastResizeClick = 0
                WINDOW_WIDTH = DEFAULT_W
                WINDOW_HEIGHT = DEFAULT_H
                MainFrame.Size = UDim2.new(0, WINDOW_WIDTH, 0, WINDOW_HEIGHT)
                fullSize = UDim2.new(0, WINDOW_WIDTH, 0, WINDOW_HEIGHT)
                minSize = UDim2.new(0, WINDOW_WIDTH, 0, HEADER_HEIGHT)
                updateFooterSizeText()
                return
            end
            lastResizeClick = now

            vdResizing = true
            vdResizeStartMouse = UserInputService:GetMouseLocation()
            vdResizeStartSize = MainFrame.Size
            updateVDResizeVisual()

            if vdRsConnection then vdRsConnection:Disconnect() end
            vdRsConnection = RunService.RenderStepped:Connect(function()
                local currentMouse = UserInputService:GetMouseLocation()
                local delta = currentMouse - vdResizeStartMouse
                local newWidth = math.max(400, vdResizeStartSize.X.Offset + delta.X)
                local newHeight = math.max(250 + FOOTER_HEIGHT, vdResizeStartSize.Y.Offset + delta.Y)
                MainFrame.Size = UDim2.new(0, newWidth, 0, newHeight)
                WINDOW_WIDTH = newWidth
                WINDOW_HEIGHT = newHeight
                fullSize = UDim2.new(0, WINDOW_WIDTH, 0, WINDOW_HEIGHT)
                minSize = UDim2.new(0, WINDOW_WIDTH, 0, HEADER_HEIGHT)
                updateFooterSizeText()
            end)

            if vdEndConnection then vdEndConnection:Disconnect() end
            vdEndConnection = UserInputService.InputEnded:Connect(function(endInput)
                if endInput == input or endInput.UserInputType == Enum.UserInputType.MouseButton1 or endInput.UserInputType == Enum.UserInputType.Touch then
                    stopVDResize()
                end
            end)
        end
    end)
end

local VDMiniFrame = Instance.new("ImageButton")
VDMiniFrame.Size = UDim2.new(0, 45, 0, 45)
VDMiniFrame.Position = UDim2.new(0.5, 30, 0, 8)
VDMiniFrame.BackgroundColor3 = Color3.fromRGB(5, 5, 5)
VDMiniFrame.BackgroundTransparency = 0.05
VDMiniFrame.ScaleType = Enum.ScaleType.Fit
VDMiniFrame.Visible = true
VDMiniFrame.Active = true
VDMiniFrame.Draggable = true
VDMiniFrame.Parent = ScreenGui

task.spawn(function()
    local ok, data = pcall(function() return game:HttpGet("https://files.catbox.moe/pfuvg5.jpg") end)
    if ok and data and type(writefile) == "function" then
        local fileName = "pixecute_vd_logov1.png"
        pcall(function() writefile(fileName, data) end)
        local getasset = (typeof(getcustomasset) == "function" and getcustomasset)
            or (typeof(getsynasset) == "function" and getsynasset)
        if getasset then
            local assetPath = getasset(fileName)
            if assetPath and assetPath ~= "" then
                VDMiniFrame.Image = assetPath
            end
        end
    end
end)

local vdMiniCorner = Instance.new("UICorner")
vdMiniCorner.CornerRadius = UDim.new(0, 10)
vdMiniCorner.Parent = VDMiniFrame
local vdMiniStroke = Instance.new("UIStroke")
vdMiniStroke.Color = Color3.fromRGB(255, 255, 255)
vdMiniStroke.Thickness = 1.5
vdMiniStroke.Parent = VDMiniFrame

local function toggleViolenceUI()
    if not ScreenGui.Enabled then return end 
    MainFrame.Visible = not MainFrame.Visible
end

VDMiniFrame.MouseButton1Click:Connect(toggleViolenceUI)

local uiShortcutConn
uiShortcutConn = UserInputService.InputBegan:Connect(function(input, processed)
    if not processed and not UserInputService:GetFocusedTextBox() then
        if input.KeyCode == Enum.KeyCode.LeftBracket then
            toggleViolenceUI()
        elseif input.KeyCode == Enum.KeyCode.RightBracket and ScreenGui and ScreenGui.Parent and ScreenGui.Enabled then
            VDMiniFrame.Visible = not VDMiniFrame.Visible
        end
    end
end)

local triggerUnload = function() ScreenGui.Enabled = false end
CloseBtn.MouseButton1Click:Connect(function()
    triggerUnload()
end)


local layoutOrder = 0
local function nextOrder()
    layoutOrder = layoutOrder + 1
    return layoutOrder
end

local function registerItem(item)
    if activeCategoryName and categoryItems[activeCategoryName] then
        table.insert(categoryItems[activeCategoryName], item)
        item.Visible = (currentCategory == activeCategoryName)
    end
end

local function MakeSection(text)
    local frame = Instance.new("Frame", Content)
    frame.Size = UDim2.new(1, 0, 0, 22)
    frame.BackgroundTransparency = 1
    frame.LayoutOrder = nextOrder()

    local label = Instance.new("TextLabel", frame)
    label.Size = UDim2.new(1, -8, 1, 0)
    label.Position = UDim2.new(0, 4, 0, 0)
    label.BackgroundTransparency = 1
    label.Text = text
    label.TextColor3 = Theme.Section
    label.Font = Enum.Font.GothamBold
    label.TextSize = 12
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.TextStrokeTransparency = 0.85

    local line = Instance.new("Frame", frame)
    line.Size = UDim2.new(1, -8, 0, 1)
    line.Position = UDim2.new(0, 4, 1, -1)
    line.BackgroundColor3 = Theme.Accent
    line.BackgroundTransparency = 0.6
    line.BorderSizePixel = 0

    registerItem(frame)
end

getgenv().ViolenceConfigRegistry = {}

local function MakeToggle(configKey, text, callback, defaultVal)
    local state = defaultVal or false

    local frame = Instance.new("Frame", Content)
    frame.Size = UDim2.new(1, 0, 0, 28)
    frame.BackgroundColor3 = Theme.SurfaceAlt
    frame.BackgroundTransparency = 0.3
    frame.BorderSizePixel = 0
    frame.LayoutOrder = nextOrder()
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 6)

    local label = Instance.new("TextLabel", frame)
    label.Size = UDim2.new(1, -50, 1, 0)
    label.Position = UDim2.new(0, 10, 0, 0)
    label.BackgroundTransparency = 1
    label.Text = text
    label.TextColor3 = state and Theme.Text or Theme.TextDim
    label.Font = Enum.Font.GothamMedium
    label.TextSize = 12
    label.TextStrokeTransparency = 0.9
    label.TextXAlignment = Enum.TextXAlignment.Left

    local indicator = Instance.new("Frame", frame)
    indicator.Size = UDim2.new(0, 36, 0, 18)
    indicator.Position = UDim2.new(1, -44, 0.5, -9)
    indicator.BackgroundColor3 = state and Theme.Accent or Theme.ToggleOff
    indicator.BorderSizePixel = 0
    Instance.new("UICorner", indicator).CornerRadius = UDim.new(0, 9)
    Instance.new("UIStroke", indicator).Color = Color3.fromRGB(80, 80, 80)

    local circle = Instance.new("Frame", indicator)
    circle.Size = UDim2.new(0, 14, 0, 14)
    circle.Position = state and UDim2.new(0, 20, 0.5, -7) or UDim2.new(0, 2, 0.5, -7)
    circle.BackgroundColor3 = Theme.Text
    circle.BorderSizePixel = 0
    Instance.new("UICorner", circle).CornerRadius = UDim.new(1, 0)

    local function updateVisual()
        if state then
            TweenService:Create(indicator, TweenInfo.new(0.15), {BackgroundColor3 = Theme.Accent}):Play()
            TweenService:Create(circle, TweenInfo.new(0.15), {Position = UDim2.new(0, 20, 0.5, -7)}):Play()
            label.TextColor3 = Theme.Text
        else
            TweenService:Create(indicator, TweenInfo.new(0.15), {BackgroundColor3 = Theme.ToggleOff}):Play()
            TweenService:Create(circle, TweenInfo.new(0.15), {Position = UDim2.new(0, 2, 0.5, -7)}):Play()
            label.TextColor3 = Theme.TextDim
        end
    end

    local btn = Instance.new("TextButton", frame)
    btn.Size = UDim2.new(1, 0, 1, 0)
    btn.BackgroundTransparency = 1
    btn.Text = ""
    btn.ZIndex = 5

    btn.MouseButton1Click:Connect(function()
        state = not state
        updateVisual()
        Notify(text, state and "Enabled" or "Disabled", 2)
        if callback then task.spawn(callback, state) end
    end)

    btn.MouseEnter:Connect(function()
        TweenService:Create(frame, TweenInfo.new(0.1), {BackgroundTransparency = 0.1}):Play()
    end)
    btn.MouseLeave:Connect(function()
        TweenService:Create(frame, TweenInfo.new(0.1), {BackgroundTransparency = 0.3}):Play()
    end)

    registerItem(frame)

    local obj = {
        SetState = function(v, silent)
            state = v
            updateVisual()
            if callback and not silent then task.spawn(callback, v) end
        end,
        GetState = function() return state end
    }
    
    if getgenv().ViolenceConfigRegistry then
        getgenv().ViolenceConfigRegistry[configKey] = { Type = "Toggle", Obj = obj }
    end

    return obj
end

local function MakeSlider(text, min, max, default, callback, decimals)
    local value = default or min

    local frame = Instance.new("Frame", Content)
    frame.Size = UDim2.new(1, 0, 0, 50)
    frame.BackgroundColor3 = Theme.SurfaceAlt
    frame.BackgroundTransparency = 0.3
    frame.BorderSizePixel = 0
    frame.LayoutOrder = nextOrder()
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 6)

    local label = Instance.new("TextLabel", frame)
    label.Size = UDim2.new(1, -60, 0, 18)
    label.Position = UDim2.new(0, 10, 0, 2)
    label.BackgroundTransparency = 1
    label.Text = text
    label.TextColor3 = Theme.TextDim
    label.Font = Enum.Font.Gotham
    label.TextSize = 11
    label.TextXAlignment = Enum.TextXAlignment.Left

    local valLabel = Instance.new("TextBox", frame)
    valLabel.Size = UDim2.new(0, 40, 0, 16)
    valLabel.Position = UDim2.new(1, -50, 0, 3)
    valLabel.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    valLabel.BackgroundTransparency = 0.5
    valLabel.Text = tostring(value)
    valLabel.TextColor3 = Theme.Accent
    valLabel.Font = Enum.Font.GothamBold
    valLabel.TextSize = 11
    valLabel.TextXAlignment = Enum.TextXAlignment.Center
    valLabel.ClearTextOnFocus = false
    
    local valCorner = Instance.new("UICorner", valLabel)
    valCorner.CornerRadius = UDim.new(0, 4)
    
    local valStroke = Instance.new("UIStroke", valLabel)
    valStroke.Color = Theme.ToggleOff
    valStroke.Thickness = 1

    local sliderBg = Instance.new("Frame", frame)
    sliderBg.Size = UDim2.new(1, -20, 0, 6)
    sliderBg.Position = UDim2.new(0, 10, 0, 28)
    sliderBg.BackgroundColor3 = Theme.ToggleOff
    sliderBg.BorderSizePixel = 0
    Instance.new("UICorner", sliderBg).CornerRadius = UDim.new(1, 0)

    local sliderFill = Instance.new("Frame", sliderBg)
    sliderFill.Size = UDim2.new((value - min) / (max - min), 0, 1, 0)
    sliderFill.BackgroundColor3 = Theme.Accent
    sliderFill.BorderSizePixel = 0
    Instance.new("UICorner", sliderFill).CornerRadius = UDim.new(1, 0)

    local sliderBtn = Instance.new("TextButton", sliderBg)
    sliderBtn.Size = UDim2.new(1, 0, 1, 10)
    sliderBtn.Position = UDim2.new(0, 0, 0, -5)
    sliderBtn.BackgroundTransparency = 1
    sliderBtn.Text = ""

    local sliding = false
    local function update(input)
        local relX = math.clamp((input.Position.X - sliderBg.AbsolutePosition.X) / sliderBg.AbsoluteSize.X, 0, 1)
        local rawValue = min + (max - min) * relX
        if decimals then
            local mult = 10^decimals
            value = math.floor(rawValue * mult + 0.5) / mult
        else
            value = math.floor(rawValue)
        end
        sliderFill.Size = UDim2.new(relX, 0, 1, 0)
        valLabel.Text = tostring(value)
        if callback then callback(value) end
    end

    sliderBtn.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            sliding = true
            update(input)
        end
    end)
    sliderBtn.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            sliding = false
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if sliding and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            update(input)
        end
    end)

    valLabel.FocusLost:Connect(function()
        local num = tonumber(valLabel.Text)
        if num then
            value = math.clamp(num, min, max)
            if decimals then
                local mult = 10^decimals
                value = math.floor(value * mult + 0.5) / mult
            else
                value = math.floor(value)
            end
            valLabel.Text = tostring(value)
            local relX = (value - min) / (max - min)
            sliderFill.Size = UDim2.new(relX, 0, 1, 0)
            if callback then callback(value) end
        else
            valLabel.Text = tostring(value)
        end
    end)

    registerItem(frame)

    local obj = {
        SetState = function(v, silent)
            value = math.clamp(v, min, max)
            valLabel.Text = tostring(value)
            local relX = (value - min) / (max - min)
            sliderFill.Size = UDim2.new(relX, 0, 1, 0)
            if callback and not silent then task.spawn(callback, value) end
        end,
        GetState = function() return value end
    }
    
    if getgenv().ViolenceConfigRegistry then
        getgenv().ViolenceConfigRegistry[text] = { Type = "Slider", Obj = obj, Default = default or min }
    end
    
    return obj
end

local function MakeButton(text, callback)
    local btn = Instance.new("TextButton", Content)
    btn.Size = UDim2.new(1, 0, 0, 26)
    btn.BackgroundColor3 = Theme.SurfaceAlt
    btn.BackgroundTransparency = 0.2
    btn.Text = text
    btn.TextColor3 = Theme.Accent
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 12
    btn.BorderSizePixel = 0
    btn.LayoutOrder = nextOrder()
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)

    btn.MouseButton1Click:Connect(function()
        if callback then task.spawn(callback) end
    end)
    btn.MouseEnter:Connect(function()
        TweenService:Create(btn, TweenInfo.new(0.1), {BackgroundTransparency = 0}):Play()
    end)
    btn.MouseLeave:Connect(function()
        TweenService:Create(btn, TweenInfo.new(0.1), {BackgroundTransparency = 0.2}):Play()
    end)

    registerItem(btn)
end

local function MakeLabel(text)
    local lbl = Instance.new("TextLabel", Content)
    lbl.Size = UDim2.new(1, -8, 0, 50)
    lbl.Position = UDim2.new(0, 4, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextColor3 = Theme.Text
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 11
    lbl.TextWrapped = true
    lbl.TextXAlignment = Enum.TextXAlignment.Center
    lbl.LayoutOrder = nextOrder()

    registerItem(lbl)
end

local ESPFolder = Instance.new("Folder")
ESPFolder.Name = "VD_ESP"
ESPFolder.Parent = GuiParent

local ESPConfig = {
    PlayerESP = false,
    GeneratorESP = false,
    HookESP = false,
    PalletESP = false,
    TrapESP = false,
    WindowESP = false,
    GateESP = false,
    ShowDistance = true,
    MaxDistance = math.huge,
}

local ESPColors = {
    Killer    = Color3.fromRGB(255, 0, 40),
    Survivor  = Color3.fromRGB(0, 140, 255),
    Generator = Color3.fromRGB(255, 115, 0),
    Hook      = Color3.fromRGB(255, 0, 200),
    Pallet    = Color3.fromRGB(255, 255, 0),
    Trap      = Color3.fromRGB(0, 255, 90),
    Window    = Color3.fromRGB(0, 240, 255),
    Gate      = Color3.fromRGB(185, 70, 255),
}

local playerESPConns = {}
local playerCharConns = {}

local function destroyPlayerESP(name)
    local folder = ESPFolder:FindFirstChild(name .. "_ESP")
    if folder then folder:Destroy() end
end

local function CreatePlayerESP(plr)
    if plr == LocalPlayer then return end
    if not plr.Character or not getRoot(plr.Character) then return end
    if ESPFolder:FindFirstChild(plr.Name .. "_ESP") then return end

    
    local holder = Instance.new("Folder")
    holder.Name = plr.Name .. "_ESP"
    holder.Parent = ESPFolder

    local highlight = Instance.new("Highlight", holder)
    highlight.Adornee = plr.Character
    highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop

    local teamColor = plr.Team and plr.Team.TeamColor.Color or Color3.fromRGB(255, 30, 45)
    local role = plr:GetAttribute("Role")
    if not role and plr.Team then
        if plr.Team.Name == "Killer" then
            role = "Killer"
        elseif plr.Team.Name == "Survivor" or plr.Team.Name == "Survivors" then
            role = "Survivor"
        end
    end
    
    local espColor = teamColor
    if role == "Killer" then
        espColor = ESPColors.Killer
    elseif role == "Survivor" then
        espColor = ESPColors.Survivor
    end

    highlight.FillColor = espColor
    highlight.OutlineColor = espColor
    highlight.FillTransparency = 0.45
    highlight.OutlineTransparency = 0
    highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop

    local head = plr.Character:FindFirstChild("Head")
    if head then
        local billboard = Instance.new("BillboardGui", holder)
        billboard.Adornee = head
        billboard.Size = UDim2.new(0, 100, 0, 150)
        billboard.StudsOffset = Vector3.new(0, 1, 0)
        billboard.AlwaysOnTop = true
        billboard.MaxDistance = math.huge

        local label = Instance.new("TextLabel", billboard)
        label.BackgroundTransparency = 1
        label.Position = UDim2.new(0, 0, 0, -50)
        label.Size = UDim2.new(0, 100, 0, 100)
        label.Font = Enum.Font.GothamBold
        label.TextSize = 14
        label.TextColor3 = espColor
        label.TextStrokeTransparency = 0.2
        label.TextYAlignment = Enum.TextYAlignment.Bottom
        label.RichText = true
        label.ZIndex = 10

        local conn
        conn = RunService.RenderStepped:Connect(function()
            if not ESPConfig.PlayerESP or not plr or not plr.Parent then
                holder:Destroy()
                conn:Disconnect()
                return
            end
            if not plr.Character or not getRoot(plr.Character) then return end

            local myChar = LocalPlayer.Character
            if myChar and getRoot(myChar) and plr.Character:FindFirstChildOfClass("Humanoid") then
                local studs = math.floor((getRoot(myChar).Position - getRoot(plr.Character).Position).Magnitude)
                local hp = plr.Character:FindFirstChildOfClass("Humanoid").Health
                
                local currentRole = plr:GetAttribute("Role")
                if not currentRole and plr.Team then
                    if plr.Team.Name == "Killer" then
                        currentRole = "Killer"
                    elseif plr.Team.Name == "Survivor" or plr.Team.Name == "Survivors" then
                        currentRole = "Survivor"
                    end
                end
                
                local currentEspColor = plr.Team and plr.Team.TeamColor.Color or Color3.fromRGB(255, 30, 45)
                if currentRole == "Killer" then
                    currentEspColor = ESPColors.Killer
                elseif currentRole == "Survivor" then
                    currentEspColor = ESPColors.Survivor
                end
                
                highlight.FillColor = currentEspColor
                label.TextColor3 = currentEspColor

                highlight.Enabled = true
                billboard.Enabled = true
                local roleTag = ""
                if currentRole == "Killer" then roleTag = "[KILLER]"
                elseif currentRole == "Survivor" then roleTag = "[SURVIVOR]" end
                
                label.Text = string.format("%s\n<font size=\"11\">%s\n(@%s)\nHP: %.0f | %sm</font>", roleTag, plr.DisplayName, plr.Name, hp, studs)
            end
        end)
        table.insert(playerESPConns, conn)
    end

    if playerCharConns[plr.Name] then
        playerCharConns[plr.Name]:Disconnect()
    end
    playerCharConns[plr.Name] = plr.CharacterAdded:Connect(function()
        destroyPlayerESP(plr.Name)
        if ESPConfig.PlayerESP then
            repeat task.wait(1) until plr.Character and getRoot(plr.Character) and plr.Character:FindFirstChildOfClass("Humanoid")
            CreatePlayerESP(plr)
        end
    end)
end

local playerAddedConn = nil
local stopPlayerESP

local function startPlayerESP()
    stopPlayerESP()
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            CreatePlayerESP(plr)
        end
    end
    if not playerAddedConn then
        playerAddedConn = Players.PlayerAdded:Connect(function(plr)
            if ESPConfig.PlayerESP then
                if playerCharConns[plr.Name] then
                    playerCharConns[plr.Name]:Disconnect()
                end
                playerCharConns[plr.Name] = plr.CharacterAdded:Connect(function()
                    if ESPConfig.PlayerESP then
                        destroyPlayerESP(plr.Name)
                        repeat task.wait(1) until plr.Character and getRoot(plr.Character) and plr.Character:FindFirstChildOfClass("Humanoid")
                        CreatePlayerESP(plr)
                    end
                end)
                if plr.Character and getRoot(plr.Character) then
                    CreatePlayerESP(plr)
                end
            end
        end)
    end
end

stopPlayerESP = function()
    for _, v in ipairs(ESPFolder:GetChildren()) do
        if v.Name:sub(-4) == "_ESP" then
            v:Destroy()
        end
    end
    for _, conn in ipairs(playerESPConns) do
        pcall(function() conn:Disconnect() end)
    end
    playerESPConns = {}
    for name, conn in pairs(playerCharConns) do
        pcall(function() conn:Disconnect() end)
    end
    playerCharConns = {}
    if playerAddedConn then
        playerAddedConn:Disconnect()
        playerAddedConn = nil
    end
end

local objectESPConns = {}

local function createObjectESP(tag, obj, displayName, color, showPercent)
    if not obj or not obj.Parent then return end
    local id = tag .. "_" .. tostring(obj:GetDebugId())
    if ESPFolder:FindFirstChild(id) then return end

    local holder = Instance.new("Folder")
    holder.Name = id
    holder.Parent = ESPFolder

    local hl = Instance.new("Highlight", holder)
    hl.Adornee = obj
    hl.FillColor = color
    hl.OutlineColor = color
    hl.FillTransparency = 0.4
    hl.OutlineTransparency = 0
    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop

    local attachPart = obj:FindFirstChild("Main") or obj:FindFirstChild("Head")
        or obj:FindFirstChild("Handle") or obj:FindFirstChild("Lever")
        or obj:FindFirstChild("Base") or obj:FindFirstChild("Tuas")
        or (obj:IsA("BasePart") and obj)
        or obj:FindFirstChildWhichIsA("BasePart")
        or obj:FindFirstChildOfClass("BasePart")
        or (function()
            for _, d in ipairs(obj:GetDescendants()) do
                if d:IsA("BasePart") then return d end
            end
        end)()
    if attachPart then
        local isLargeText = showPercent or (tag == "TrapESP")
        local bb = Instance.new("BillboardGui", holder)
        bb.Adornee = attachPart
        bb.Size = isLargeText and UDim2.new(0, 110, 0, 44) or UDim2.new(0, 90, 0, 36)
        bb.StudsOffset = Vector3.new(0, 3, 0)
        bb.AlwaysOnTop = true
        bb.MaxDistance = math.huge

        local txt = Instance.new("TextLabel", bb)
        txt.Size = UDim2.new(1, 0, 1, 0)
        txt.BackgroundTransparency = 1
        txt.Font = Enum.Font.GothamBold
        txt.TextSize = isLargeText and 13 or 10
        txt.TextColor3 = color
        txt.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
        txt.TextStrokeTransparency = 0
        txt.TextYAlignment = Enum.TextYAlignment.Center

        local conn
        conn = task.spawn(function()
            while task.wait(0.25) do
                if not obj or not obj.Parent then
                    holder:Destroy()
                    break
                end

            if not ESPConfig[tag] then
                holder:Destroy()
                break
            end

                local myRoot = LocalPlayer.Character and getRoot(LocalPlayer.Character)
                
                if myRoot and attachPart and attachPart.Parent then

            local dist = math.floor((myRoot.Position - attachPart.Position).Magnitude)

            hl.Enabled = true
            bb.Enabled = true

            local display = displayName
            if showPercent then
                local function getObjectProgress(targetObj)
                    if not targetObj then return 0 end
                    local progAttr = targetObj:GetAttribute("Progress") or targetObj:GetAttribute("RepairProgress") or targetObj:GetAttribute("OpenProgress") or targetObj:GetAttribute("ActivationProgress") or targetObj:GetAttribute("LeverProgress") or targetObj:GetAttribute("PullProgress")
                    if progAttr then return progAttr end
                    
                    for _, name in ipairs({"Progress", "RepairProgress", "OpenProgress", "ActivationProgress", "LeverProgress", "PullProgress"}) do
                        local valObj = targetObj:FindFirstChild(name)
                        if valObj and (valObj:IsA("NumberValue") or valObj:IsA("IntValue") or valObj:IsA("DoubleConstrainedValue")) then
                            return valObj.Value
                        end
                    end
                    
                    local main = targetObj:FindFirstChild("Main") or targetObj:FindFirstChild("Head") or targetObj:FindFirstChildWhichIsA("BasePart")
                    if main then
                        local mAttr = main:GetAttribute("Progress") or main:GetAttribute("RepairProgress") or main:GetAttribute("OpenProgress") or main:GetAttribute("ActivationProgress") or main:GetAttribute("LeverProgress") or main:GetAttribute("PullProgress")
                        if mAttr then return mAttr end
                        
                        for _, name in ipairs({"Progress", "RepairProgress", "OpenProgress", "ActivationProgress", "LeverProgress", "PullProgress"}) do
                            local valObj = main:FindFirstChild(name)
                            if valObj and (valObj:IsA("NumberValue") or valObj:IsA("IntValue") or valObj:IsA("DoubleConstrainedValue")) then
                                return valObj.Value
                            end
                        end
                    end
                    
                    if targetObj.Parent then
                        local pAttr = targetObj.Parent:GetAttribute("Progress") or targetObj.Parent:GetAttribute("RepairProgress") or targetObj.Parent:GetAttribute("OpenProgress") or targetObj.Parent:GetAttribute("ActivationProgress") or targetObj.Parent:GetAttribute("LeverProgress") or targetObj.Parent:GetAttribute("PullProgress")
                        if pAttr then return pAttr end
                        
                        for _, name in ipairs({"Progress", "RepairProgress", "OpenProgress", "ActivationProgress", "LeverProgress", "PullProgress"}) do
                            local valObj = targetObj.Parent:FindFirstChild(name)
                            if valObj and (valObj:IsA("NumberValue") or valObj:IsA("IntValue") or valObj:IsA("DoubleConstrainedValue")) then
                                return valObj.Value
                            end
                        end
                    end
                    
                    return 0
                end
                
                
                if displayName == "Lever" then
                    local prog = getObjectProgress(obj)
                    local pct = math.floor(prog > 1 and prog or (prog * 100))
                    if pct >= 100 then pct = 100 end
                    if pct < 0 then pct = 0 end
                    display = displayName .. " [" .. pct .. "%]"
                    if pct == 100 then
                        hl.FillColor = Color3.fromRGB(50, 255, 50) 
                        txt.TextColor3 = Color3.fromRGB(50, 255, 50)
                    else
                        hl.FillColor = color
                        txt.TextColor3 = color
                    end
                elseif tag == "GeneratorESP" then
                    local prog = getObjectProgress(obj)
                    local pct = math.floor(prog > 1 and prog or (prog * 100))
                    if pct >= 100 then pct = 100 end
                    if pct < 0 then pct = 0 end
                    display = displayName .. " [" .. pct .. "%]"
                    if pct == 100 then
                        hl.FillColor = Color3.fromRGB(50, 255, 50) 
                        txt.TextColor3 = Color3.fromRGB(50, 255, 50)
                    else
                        hl.FillColor = color
                        txt.TextColor3 = color
                    end
                else
                    
                    hl.FillColor = color
                    txt.TextColor3 = color
                end
            end

            if ESPConfig.ShowDistance then
                display = display .. "\n" .. dist .. "m"
            end
            txt.Text = display
                end 
            end 
        end)
        if conn then
            table.insert(objectESPConns, {thread = conn, tag = tag})
        end
    end
end

local function clearObjectESPByTag(tag)
    for _, child in ipairs(ESPFolder:GetChildren()) do
        if tag == "All" or string.sub(child.Name, 1, #tag) == tag then
            pcall(function() child:Destroy() end)
        end
    end
    
    local remaining = {}
    for _, entry in ipairs(objectESPConns) do
        if tag == "All" or (type(entry) == "table" and entry.tag == tag) then
            if type(entry) == "table" and type(entry.thread) == "thread" then
                pcall(function() task.cancel(entry.thread) end)
            elseif type(entry) == "thread" then
                pcall(function() task.cancel(entry) end)
            end
        else
            table.insert(remaining, entry)
        end
    end
    objectESPConns = remaining
end

local function refreshObjectESP()
    clearObjectESPByTag("GeneratorESP")
    clearObjectESPByTag("HookESP")
    clearObjectESPByTag("PalletESP")
    clearObjectESPByTag("WindowESP")
    clearObjectESPByTag("GateESP")
    clearObjectESPByTag("ZombieESP")

    local mapFolder = workspace:FindFirstChild("Map") or workspace:FindFirstChild("MapLighting")
    local rootArea = mapFolder or workspace

    local count = 0
    local queue = rootArea:GetChildren()
    
    while #queue > 0 do
        local obj = table.remove(queue, #queue)
        
        for _, child in ipairs(obj:GetChildren()) do
            table.insert(queue, child)
        end
        
        count = count + 1
        if count % 1000 == 0 then task.wait() end 
        
        if obj:IsA("Model") then
            local name = obj.Name
            
            if name == "Generator" and ESPConfig.GeneratorESP then
                if obj:FindFirstChild("Main") or obj:FindFirstChildWhichIsA("BasePart") then
                    createObjectESP("GeneratorESP", obj, "Generator", ESPColors.Generator, true)
                end
            elseif name == "Hook" and ESPConfig.HookESP then
                createObjectESP("HookESP", obj, "Hook", ESPColors.Hook, false)
            elseif string.lower(name) == "newpallet" and obj.Parent and string.lower(obj.Parent.Name) == "pallets" and Workspace:FindFirstChild("Map") and obj:IsDescendantOf(Workspace.Map) and ESPConfig.PalletESP then
                createObjectESP("PalletESP", obj, "Pallet", ESPColors.Pallet, false)
            elseif string.find(string.lower(name), "trap", 1, true) and (obj:IsA("Model") or obj:IsA("BasePart")) and ESPConfig.TrapESP then
                createObjectESP("TrapESP", obj, "Trap", ESPColors.Trap, false)
            elseif (name == "Window" or name == "Vault") and ESPConfig.WindowESP then
                createObjectESP("WindowESP", obj, "Window", ESPColors.Window, false)
            elseif (name == "Lever" or name == "Gate" or name == "ExitGate" or name == "Escape" or name == "Exit"
                or name == "GateLever" or name == "PullLever" or name == "SwitchLever" or name == "Switch" or name == "Tuas"
                or name:lower():find("lever")) and ESPConfig.GateESP then
                local isLever = (name == "Lever" or name == "GateLever" or name == "PullLever"
                    or name == "SwitchLever" or name == "Switch" or name == "Tuas"
                    or (name:lower():find("lever") ~= nil))
                local displayName = isLever and "Lever" or "Exit Gate"
                createObjectESP("GateESP", obj, displayName, ESPColors.Gate, true)
            elseif string.match(string.lower(name), "^scp%d*$") and ESPConfig.ZombieESP then
                local num = string.match(string.lower(name), "^scp(%d*)$")
                local dName = "SCP " .. (num == "" and "1" or num)
                createObjectESP("ZombieESP", obj, dName, Color3.fromRGB(128, 0, 128), true)
            end
        end
    end
end


pcall(function()
    local mapFolder = workspace:FindFirstChild("Map") or workspace:FindFirstChild("MapLighting")
    local rootArea = mapFolder or workspace
    
    rootArea.DescendantAdded:Connect(function(descendant)
        if descendant.Name == "Generator" and ESPConfig.GeneratorESP then
            task.wait(1)
            refreshObjectESP()
            Notify("ESP Info", "New Generator Spawned!", 2)
        elseif string.match(string.lower(descendant.Name), "^scp%d*$") and descendant:IsA("Model") and ESPConfig.ZombieESP then
            task.wait(1)
            refreshObjectESP()
        end
    end)
end)

task.spawn(function()
    while task.wait(5) do
        if ESPConfig.PlayerESP then
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LocalPlayer and plr.Character and getRoot(plr.Character) then
                    if not ESPFolder:FindFirstChild(plr.Name .. "_ESP") then
                        CreatePlayerESP(plr)
                    end
                end
            end
        end
    end
end)

local autoAttackActive = false
local killAllActive = false
local wasKillAllEnabled = false


activeCategoryName = "ESP"
MakeSection("PLAYER ESP")

MakeToggle("PlayerESP", "Player ESP", function(val)
    ESPConfig.PlayerESP = val
    if val then
        startPlayerESP()
    else
        stopPlayerESP()
    end
end)

MakeSection("OBJECT ESP")

MakeToggle("GeneratorESP", "Generator ESP", function(val)
    ESPConfig.GeneratorESP = val
    if val then refreshObjectESP() else clearObjectESPByTag("GeneratorESP") end
end)

MakeToggle("HookESP", "Hook ESP", function(val)
    ESPConfig.HookESP = val
    if val then refreshObjectESP() else clearObjectESPByTag("HookESP") end
end)

MakeToggle("PalletESP", "Pallet ESP", function(val)
    ESPConfig.PalletESP = val
    if val then refreshObjectESP() else clearObjectESPByTag("PalletESP") end
end)

MakeToggle("TrapESP", "Trap ESP", function(val)
    ESPConfig.TrapESP = val
    if val then
        refreshObjectESP()
        task.spawn(function()
            while ESPConfig.TrapESP do
                task.wait(15)
                if ESPConfig.TrapESP then
                    pcall(refreshObjectESP)
                end
            end
        end)
    else
        clearObjectESPByTag("TrapESP")
    end
end)

MakeToggle("WindowESP", "Window ESP", function(val)
    ESPConfig.WindowESP = val
    if val then refreshObjectESP() else clearObjectESPByTag("WindowESP") end
end)

MakeToggle("GateESP", "Gate & Lever ESP", function(val)
    ESPConfig.GateESP = val
    if val then refreshObjectESP() else clearObjectESPByTag("GateESP") end
end)

MakeToggle("ZombieESP", "Zombie ESP", function(val)
    ESPConfig.ZombieESP = val
    if val then refreshObjectESP() else clearObjectESPByTag("ZombieESP") end
end)

activeCategoryName = "Auto Features"
MakeSection("AUTO FEATURES")

MakeToggle("KebalTwistOfFate", "Kebal Twist of Fate", function(val)
    kebalTwistActive = val
    if val then
        if not godModeConnection then
            godModeConnection = RunService.Heartbeat:Connect(function()
                local c = LocalPlayer.Character
                local h = c and c:FindFirstChildOfClass("Humanoid")
                if h then
                    pcall(function()
                        if h.MaxHealth < 999999 then h.MaxHealth = 999999 end
                        if h.Health < 50 or h.Health < h.MaxHealth then
                            h.Health = 999999
                        end
                    end)
                end
                
                if c and (c:GetAttribute("Knocked") or c:GetAttribute("IsDead") or (h and h.Health <= 1)) then
                    pcall(function()
                        local remotes = ReplicatedStorage:FindFirstChild("Remotes")
                        if remotes then
                            local healing = remotes:FindFirstChild("Healing")
                            local collision = remotes:FindFirstChild("Collision")
                            if healing and healing:FindFirstChild("Reset") then
                                healing.Reset:FireServer(LocalPlayer)
                            end
                            if collision and collision:FindFirstChild("EnableCollision") then
                                collision.EnableCollision:FireServer()
                            end
                        end
                    end)
                end
                
                if c then
                    pcall(function()
                        if c:GetAttribute("Knocked") == true then c:SetAttribute("Knocked", false) end
                        if c:GetAttribute("Winded") == true then c:SetAttribute("Winded", false) end
                        if c:GetAttribute("IsDead") == true then c:SetAttribute("IsDead", false) end
                        
                        local searchAreas = {c, LocalPlayer:FindFirstChild("PlayerGui")}
                        for _, area in ipairs(searchAreas) do
                            if area then
                                local vals = area:FindFirstChild("Values")
                                if vals then
                                    local stat = vals:FindFirstChild("status")
                                    if stat then
                                        local winded = stat:FindFirstChild("Winded")
                                        if winded then winded:Destroy() end
                                        local knocked = stat:FindFirstChild("Knocked")
                                        if knocked then knocked:Destroy() end
                                    end
                                end
                            end
                        end
                    end)
                end
            end)
        end
        UICommunicationEvent:Fire("ShowNotification", "Kebal Twist", "God Mode & Auto-Revive Activated", 2)
    else
        if godModeConnection then
            godModeConnection:Disconnect()
            godModeConnection = nil
        end
        pcall(function()
            local c = LocalPlayer.Character
            local h = c and c:FindFirstChildOfClass("Humanoid")
            if h then
                h.MaxHealth = 100
                h.Health = 100
            end
        end)
        UICommunicationEvent:Fire("ShowNotification", "Kebal Twist", "God Mode Deactivated", 2)
    end
end)

MakeButton("Instant Self Heal/Revive", function()
    pcall(function()
        local remotes = ReplicatedStorage:FindFirstChild("Remotes")
        if remotes then
            local healing = remotes:FindFirstChild("Healing")
            local collision = remotes:FindFirstChild("Collision")
            
            local healingSuccess = false
            if healing and healing:FindFirstChild("Reset") then
                healing.Reset:FireServer(LocalPlayer)
                healingSuccess = true
            end
            
            local collisionSuccess = false
            if collision and collision:FindFirstChild("EnableCollision") then
                collision.EnableCollision:FireServer()
                collisionSuccess = true
            end
            
            if healingSuccess or collisionSuccess then
                UICommunicationEvent:Fire("ShowNotification", "Self Heal", "Instantly self-healed and restored collision!", 2)
            else
                UICommunicationEvent:Fire("ShowNotification", "Self Heal", "Remotes not found", 2)
            end
        end
    end)
end)

local VirtualInputManager = game:GetService("VirtualInputManager")

local function MakeTextBox(text, defaultVal, callback)
    local frame = Instance.new("Frame", Content)
    frame.Size = UDim2.new(1, 0, 0, 45)
    frame.BackgroundColor3 = Theme.SurfaceAlt
    frame.BackgroundTransparency = 0.3
    frame.BorderSizePixel = 0
    frame.LayoutOrder = nextOrder()
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 6)

    local label = Instance.new("TextLabel", frame)
    label.Size = UDim2.new(0.6, 0, 1, 0)
    label.Position = UDim2.new(0, 10, 0, 0)
    label.BackgroundTransparency = 1
    label.Text = text
    label.TextColor3 = Theme.TextDim
    label.Font = Enum.Font.Gotham
    label.TextSize = 11
    label.TextXAlignment = Enum.TextXAlignment.Left

    local box = Instance.new("TextBox", frame)
    box.Size = UDim2.new(0, 60, 0, 24)
    box.Position = UDim2.new(1, -70, 0.5, -12)
    box.BackgroundColor3 = Theme.SurfaceAlt
    box.BorderSizePixel = 1
    box.BorderColor3 = Theme.ToggleOff
    box.Text = tostring(defaultVal)
    box.TextColor3 = Color3.fromRGB(255, 255, 255)
    box.Font = Enum.Font.GothamBold
    box.TextSize = 11
    Instance.new("UICorner", box).CornerRadius = UDim.new(0, 4)

    box.FocusLost:Connect(function(enterPressed)
        if type(defaultVal) == "number" then
            local num = tonumber(box.Text)
            if num then
                if callback then callback(num) end
            else
                box.Text = tostring(getgenv().SpeedBoostMultiplier or 0.03)
            end
        else
            if callback then callback(box.Text) end
        end
    end)
    
    registerItem(frame)
    
    return {
        GetText = function() return box.Text end,
        SetText = function(txt) box.Text = tostring(txt) end
    }
end

local function getKillerPosition()
    -- 1. Check players
    local players = game:GetService("Players"):GetPlayers()
    for _, p in ipairs(players) do
        if p ~= LocalPlayer then
            local role = p:GetAttribute("Role")
            local teamName = p.Team and p.Team.Name or ""
            if (role and string.lower(tostring(role)) == "killer") or string.lower(teamName) == "killer" then
                local char = p.Character
                local root = char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Head"))
                if root then
                    return root.Position
                end
            end
        end
    end
    -- 2. Fallback: Check workspace for models containing "Killer" or "Jason"
    for _, obj in ipairs(workspace:GetChildren()) do
        if obj:IsA("Model") and obj:FindFirstChildOfClass("Humanoid") and obj ~= LocalPlayer.Character then
            local nameLower = string.lower(obj.Name)
            if string.find(nameLower, "killer") or string.find(nameLower, "jason") then
                local root = obj:FindFirstChild("HumanoidRootPart") or obj:FindFirstChild("Head")
                if root then
                    return root.Position
                end
            end
        end
    end
    return nil
end

local function getGatePoints()
    local points = {}
    local map = workspace:FindFirstChild("Map")
    local searchFolder = map or workspace
    for _, obj in ipairs(searchFolder:GetDescendants()) do
        if obj.Name == "gate" and obj:IsA("BasePart") then
            local parent = obj.Parent
            if not (parent and parent.Name == "Gate") then
                table.insert(points, obj)
            end
        end
    end
    return points
end

activeCategoryName = "Auto Features"

MakeToggle("AutoGen", "Perfect Skill Check", function(val)
    getgenv().AutoPerfectActive = val
    if val and getgenv().InitializeAutoPerfect then
        getgenv().InitializeAutoPerfect()
    end
end)

local originalHealRemotes = {}

MakeToggle("AntiFailGen", "Anti-Fail Skill Check", function(val)
    getgenv().AntiFailGenActive = val
    pcall(function()
        local remotes = game:GetService("ReplicatedStorage"):FindFirstChild("Remotes")
        if remotes then
            local heal = remotes:FindFirstChild("Healing")
            if heal then
                if val then
                    local names = {"SkillCheckResultEvent", "SkillCheckFailEvent", "SkillCheckEvent"}
                    for _, n in ipairs(names) do
                        local r = heal:FindFirstChild(n)
                        if r and not r:GetAttribute("IsDummy") then
                            if not originalHealRemotes[n] then originalHealRemotes[n] = r:Clone() end
                            local dummy = Instance.new("RemoteEvent")
                            dummy.Name = r.Name
                            dummy:SetAttribute("IsDummy", true)
                            dummy.Parent = heal
                            r:Destroy()
                        end
                    end
                else
                    for n, r in pairs(originalHealRemotes) do
                        local dummy = heal:FindFirstChild(n)
                        if dummy and dummy:GetAttribute("IsDummy") then
                            dummy:Destroy()
                        end
                        if not heal:FindFirstChild(n) then
                            local orig = r:Clone()
                            orig.Parent = heal
                        end
                    end
                end
            end
        end
    end)
end)

MakeToggle("VDSpeedBoost", "Speed Boost (Violence)", function(val)
    getgenv().SpeedBoostActive = val
    if type(speedTrailOn) == "boolean" and speedTrailOn then
        if val then
            if type(addSelendang) == "function" and LocalPlayer and LocalPlayer.Character then addSelendang(LocalPlayer.Character) end
        else
            if type(speedOn) == "boolean" and not speedOn and type(removeSelendang) == "function" then removeSelendang() end
        end
    end
end)

MakeSlider("Speed Boost Value (Studs)", 0.000, 0.100, getgenv().SpeedBoostMultiplier or 0.03, function(val)
    getgenv().SpeedBoostMultiplier = val
end, 3)

getgenv().AntiFallActive = getgenv().AntiFallActive or false
local originalFallRemote = nil

MakeToggle("AntiFall", "Anti Fall", function(val)
    getgenv().AntiFallActive = val
end)

getgenv().PerfectLandingActive = getgenv().PerfectLandingActive or false
getgenv().PerfectLandingSpeed = getgenv().PerfectLandingSpeed or 0.01
getgenv().PerfectLandingDuration = getgenv().PerfectLandingDuration or 3

MakeToggle("PerfectLanding", "Perfect Landing", function(val)
    getgenv().PerfectLandingActive = val
end)
MakeSlider("Perfect Speed", 0, 1.0, 0.01, function(val)
    getgenv().PerfectLandingSpeed = val
end, 2)
MakeSlider("Perfect Duration", 1, 10, 3, function(val)
    getgenv().PerfectLandingDuration = val
end)

getgenv().VaultLandingActive = getgenv().VaultLandingActive or false
getgenv().VaultLandingSpeed = getgenv().VaultLandingSpeed or 0.01
getgenv().VaultLandingDuration = getgenv().VaultLandingDuration or 3

MakeToggle("VaultLanding", "Vault Landing", function(val)
    getgenv().VaultLandingActive = val
end)
MakeSlider("Vault Speed", 0, 1.0, 0.01, function(val)
    getgenv().VaultLandingSpeed = val
end, 2)
MakeSlider("Vault Duration", 1, 10, 3, function(val)
    getgenv().VaultLandingDuration = val
end)

task.spawn(function()
    while true do
        pcall(function()
            local remotes = game:GetService("ReplicatedStorage"):FindFirstChild("Remotes")
            if remotes then
                local mechanics = remotes:FindFirstChild("Mechanics")
                if mechanics then
                    local fall = mechanics:FindFirstChild("Fall")
                    
                    if fall and not fall:GetAttribute("IsDummy") then
                        originalFallRemote = fall:Clone()
                        
                        if getgenv().AntiFallActive then
                            local dummy = Instance.new("RemoteEvent")
                            dummy.Name = fall.Name
                            dummy:SetAttribute("IsDummy", true)
                            dummy.Parent = mechanics
                            fall:Destroy()
                        end
                    elseif getgenv().AntiFallActive == false then
                        if fall and fall:GetAttribute("IsDummy") then
                            fall:Destroy()
                        end
                        if not mechanics:FindFirstChild("Fall") and originalFallRemote then
                            local orig = originalFallRemote:Clone()
                            orig.Parent = mechanics
                        end
                    end
                end
            end
        end)
        task.wait(1)
    end
end)

local aimbotActive = false
local crosshairDot = nil
local camera = workspace.CurrentCamera

activeCategoryName = "Visual"
MakeSection("CROSSHAIR")

local crosshairOffsetX = 0
local crosshairOffsetY = -20
local crosshairSize = 10

MakeToggle("CrosshairToggle", "External Crosshair", function(val)
    if val then
        if not crosshairDot then
            local cg = Instance.new("ScreenGui")
            cg.Name = "ViolenceDistrictCrosshair"
            cg.ResetOnSpawn = false
            pcall(function() cg.Parent = game:GetService("CoreGui") end)
            if not cg.Parent then cg.Parent = LocalPlayer:WaitForChild("PlayerGui") end
            
            local f = Instance.new("Frame")
            f.Name = "Dot"
            f.Size = UDim2.new(0, crosshairSize, 0, crosshairSize)
            f.AnchorPoint = Vector2.new(0.5, 0.5)
            f.Position = UDim2.new(0.5, crosshairOffsetX, 0.5, crosshairOffsetY)
            f.BackgroundColor3 = Color3.fromRGB(0, 255, 0)
            f.BorderSizePixel = 0
            
            local c = Instance.new("UICorner")
            c.CornerRadius = UDim.new(1, 0)
            c.Parent = f
            f.Parent = cg
            crosshairDot = cg
        end
        crosshairDot.Enabled = true
    else
        if crosshairDot then crosshairDot.Enabled = false end
    end
end)

MakeSlider("Crosshair X Offset", -200, 200, 0, function(val)
    crosshairOffsetX = val
    if crosshairDot and crosshairDot:FindFirstChild("Dot") then
        crosshairDot.Dot.Position = UDim2.new(0.5, crosshairOffsetX, 0.5, crosshairOffsetY)
    end
end)

MakeSlider("Crosshair Y Offset", -200, 200, -20, function(val)
    crosshairOffsetY = val
    if crosshairDot and crosshairDot:FindFirstChild("Dot") then
        crosshairDot.Dot.Position = UDim2.new(0.5, crosshairOffsetX, 0.5, crosshairOffsetY)
    end
end)

MakeSlider("Crosshair Size", 2, 30, 10, function(val)
    crosshairSize = val
    if crosshairDot and crosshairDot:FindFirstChild("Dot") then
        crosshairDot.Dot.Size = UDim2.new(0, crosshairSize, 0, crosshairSize)
    end
end)

activeCategoryName = "Survivor"
MakeSection("AUTO ESCAPE")

_G.AutoShootTargetType = "Killer"

local function getClosestKillerCharacter()
    local char = LocalPlayer.Character
    local myHrp = char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Head"))
    local myPos = myHrp and myHrp.Position
    local closest, shortest = nil, math.huge
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer then
            local role = p:GetAttribute("Role")
            if not role and p.Team then
                role = p.Team.Name
            end
            if role and string.lower(tostring(role)) == "killer" then
                local kChar = p.Character
                if kChar then
                    local kPart = kChar:FindFirstChild("HumanoidRootPart") or kChar:FindFirstChild("Head") or kChar.PrimaryPart
                    local kHum = kChar:FindFirstChildOfClass("Humanoid")
                    if kPart and (not kHum or kHum.Health > 0) then
                        local dist = myPos and (kPart.Position - myPos).Magnitude or 0
                        if dist < shortest then
                            shortest = dist
                            closest = kChar
                        end
                    end
                end
            end
        end
    end
    return closest
end

getgenv().VDFastVaultActive = false
getgenv().VDSurvivorVaultOrigEval = getgenv().VDSurvivorVaultOrigEval or nil
MakeToggle("FastVault", "Always Fast Vault", function(val)
    getgenv().VDFastVaultActive = val
    pcall(function()
        local mods = ReplicatedStorage:FindFirstChild("Modules")
        local surv = mods and mods:FindFirstChild("Survivors")
        local svMod = surv and surv:FindFirstChild("SurvivorVault")
        if svMod and svMod:IsA("ModuleScript") then
            local sv = require(svMod)
            if type(sv) == "table" and type(sv.evaluate) == "function" then
                if val then
                    if not getgenv().VDSurvivorVaultOrigEval then
                        getgenv().VDSurvivorVaultOrigEval = sv.evaluate
                    end
                    sv.evaluate = function(...)
                        if getgenv().VDFastVaultActive then
                            return true, "ready", 99
                        end
                        return getgenv().VDSurvivorVaultOrigEval(...)
                    end
                elseif getgenv().VDSurvivorVaultOrigEval then
                    sv.evaluate = getgenv().VDSurvivorVaultOrigEval
                end
            end
        end
    end)
end)

local function ShootKiller()
    local char = LocalPlayer.Character
    if not char then return end
    
    local hum = char:FindFirstChildOfClass("Humanoid")
    
    local gun = char:FindFirstChild("Twist of Fate") 
        or LocalPlayer.Backpack:FindFirstChild("Twist of Fate")
        
    local skinGun = char:FindFirstChild("EmperorGun") 
        or char:FindFirstChild("Emperor") 
        or char:FindFirstChild("Awp")
        or (char:FindFirstChild("Right Arm") and (char["Right Arm"]:FindFirstChild("EmperorGun") or char["Right Arm"]:FindFirstChild("Emperor") or char["Right Arm"]:FindFirstChild("Awp")))

    if not gun and skinGun then
        local dummy = Instance.new("Tool")
        dummy.Name = "Twist of Fate"
        pcall(function()
            dummy.Parent = char
        end)
        gun = dummy
    end
    
    if not gun then
        gun = char:FindFirstChildWhichIsA("Tool") or LocalPlayer.Backpack:FindFirstChildWhichIsA("Tool")
    end
        
    if not gun or not hum then
        Notify("Auto Escape", "You must have Twist of Fate or a Gun Skin equipped!", 3)
        return
    end
    
    if gun.Parent == LocalPlayer.Backpack then
        hum:EquipTool(gun)
        task.wait(0.1)
    end
    
    local closestTarget = getClosestKillerCharacter()
    
    if closestTarget then
        local remote = ReplicatedStorage:FindFirstChild("Remotes")
        if remote then
            local items = remote:FindFirstChild("Items")
            if items then
                local twist = items:FindFirstChild("Twist of Fate")
                if twist then
                    local fireRemote = twist:FindFirstChild("Fire") or twist:FindFirstChild("VisualizeBullet")
                    if fireRemote then
                        local targetPart = closestTarget:FindFirstChild("UpperTorso")
                            or closestTarget:FindFirstChild("Torso")
                            or closestTarget:FindFirstChild("LowerTorso")
                            or closestTarget:FindFirstChild("HumanoidRootPart")
                        local targetPos = targetPart and targetPart.Position or closestTarget.PrimaryPart.Position
                        
                        local myPos = char:FindFirstChild("HumanoidRootPart") and char.HumanoidRootPart.Position or char.PrimaryPart.Position
                        
                        local gunPos = myPos
                        if gun and gun:FindFirstChild("Handle") then gunPos = gun.Handle.Position end
                        local dir = (targetPos - gunPos).Unit
                        
                        local itemArg = gun
                        local character = LocalPlayer.Character
                        if character then
                            local twistOfFateTool = character:FindFirstChild("Twist of Fate")
                            local skinInRightArm = nil
                            if twistOfFateTool and twistOfFateTool:FindFirstChild("Right Arm") then
                                skinInRightArm = twistOfFateTool["Right Arm"]:FindFirstChild("EmperorGun")
                                    or twistOfFateTool["Right Arm"]:FindFirstChild("Emperor")
                                    or twistOfFateTool["Right Arm"]:FindFirstChild("Awp")
                                    or twistOfFateTool["Right Arm"]:FindFirstChild("gun")
                            end
                            
                            local skinGun = skinInRightArm
                                or character:FindFirstChild("EmperorGun") 
                                or character:FindFirstChild("Emperor") 
                                or character:FindFirstChild("Awp")
                                or character:FindFirstChild("gun")
                                or (character:FindFirstChild("Right Arm") and (character["Right Arm"]:FindFirstChild("EmperorGun") or character["Right Arm"]:FindFirstChild("Emperor") or character["Right Arm"]:FindFirstChild("Awp") or character["Right Arm"]:FindFirstChild("gun")))
                            
                            if skinGun then
                                itemArg = skinGun
                            elseif twistOfFateTool then
                                itemArg = twistOfFateTool
                            else
                                local realItem = LocalPlayer.Backpack:FindFirstChild("Twist of Fate")
                                if realItem then
                                    itemArg = realItem
                                else
                                    local fallbackTool = character:FindFirstChildWhichIsA("Tool") or LocalPlayer.Backpack:FindFirstChildWhichIsA("Tool")
                                    if fallbackTool then
                                        itemArg = fallbackTool
                                    end
                                end
                            end
                        end
                        
                        print("[CIT DEBUG] Gun Tool:", tostring(itemArg), "Remote:", tostring(fireRemote.Name), "Parent:", tostring(fireRemote.Parent.Name))
                        print("[CIT DEBUG] Direction:", tostring(dir))

                        local success, err = pcall(function()
                            fireRemote:FireServer(itemArg, dir)
                        end)
                        

                        
                        if success then
                            Notify("Auto Escape", "Shot fired at Killer!", 3)
                        else
                            Notify("Auto Escape", "Shoot Error: " .. tostring(err), 4)
                            warn("[CIT ERROR] Shoot failed:", err)
                        end
                    else
                        Notify("Auto Escape", "Remote Fire/VisualizeBullet not found!", 3)
                    end
                else
                    Notify("Auto Escape", "Twist of Fate folder not found in Remotes!", 3)
                end
            else
                Notify("Auto Escape", "Items folder not found in Remotes!", 3)
            end
        else
            Notify("Auto Escape", "Remotes folder not found in ReplicatedStorage!", 3)
        end
    else
        local targetDisplay = targetType
        if targetType == "SCP" then targetDisplay = "SCP/Zombie" end
        Notify("Auto Escape", targetDisplay .. " not found nearby!", 3)
    end
end

task.spawn(function()
    pcall(function()
        local twistFolder = ReplicatedStorage:WaitForChild("Remotes", 999999):WaitForChild("Items", 999999):WaitForChild("Twist of Fate", 999999)
        local fireRemote = twistFolder:WaitForChild("Fire", 999999)
        
        for _, connection in ipairs(getconnections(fireRemote.OnClientEvent)) do
            connection:Disable()
        end
    end)
end)

local mobileEscapeBtn
local function CreateMobileEscapeButton()
    if mobileEscapeBtn then return end
    
    local sg = Instance.new("ScreenGui")
    sg.Name = "VDEscapeMobileUI"
    sg.ResetOnSpawn = false
    
    local coreGui = game:GetService("CoreGui")
    if coreGui then
        sg.Parent = coreGui
    else
        sg.Parent = LocalPlayer:WaitForChild("PlayerGui")
    end
    
    mobileEscapeBtn = Instance.new("TextButton")
    mobileEscapeBtn.Name = "EscapeBtn"
    mobileEscapeBtn.Size = UDim2.new(0, 60, 0, 60)
    mobileEscapeBtn.Position = UDim2.new(1, -80, 0.5, 0)
    mobileEscapeBtn.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
    mobileEscapeBtn.BorderColor3 = Color3.fromRGB(255, 50, 50)
    mobileEscapeBtn.BorderSizePixel = 2
    mobileEscapeBtn.Text = "AUTO\nSHOOT"
    mobileEscapeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    mobileEscapeBtn.Font = Enum.Font.GothamBold
    mobileEscapeBtn.TextSize = 10
    mobileEscapeBtn.Parent = sg
    
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0.5, 0)
    corner.Parent = mobileEscapeBtn
    
    local dragging, dragInput, dragStart, startPos
    mobileEscapeBtn.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = mobileEscapeBtn.Position
        end
    end)
    mobileEscapeBtn.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if input == dragInput and dragging then
            local delta = input.Position - dragStart
            mobileEscapeBtn.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
    
    mobileEscapeBtn.MouseButton1Click:Connect(function()
        ShootKiller()
    end)
end

if UserInputService.TouchEnabled then
    CreateMobileEscapeButton()
end

getgenv().VDAutoShootKeyE = false
MakeToggle("AutoShootKeyE", "Enable Keybind [E] Shoot", function(val)
    getgenv().VDAutoShootKeyE = val
end)

MakeButton("Auto Shoot (Escape Carry) [E]", function()
    ShootKiller()
end)


UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed or UserInputService:GetFocusedTextBox() then return end
    if input.KeyCode == Enum.KeyCode.E and getgenv().VDAutoShootKeyE then
        ShootKiller()
    end
end)

_G.VDAutoCarryFailsafe = false

local function isCarryingSurvivor()
    if not _G.VDAutoCarryFailsafe then return false end
    local char = LocalPlayer.Character
    if not char then return false end
    for _, v in ipairs(char:GetDescendants()) do
        if v:IsA("Weld") or v:IsA("Motor6D") or v:IsA("WeldConstraint") then
            local p1 = v.Part1 and v.Part1.Parent
            local p0 = v.Part0 and v.Part0.Parent
            if (p1 and Players:GetPlayerFromCharacter(p1) and p1 ~= char) or 
               (p0 and Players:GetPlayerFromCharacter(p0) and p0 ~= char) then
                return true
            end
        end
    end
    return false
end

local isBusyWithSurvivor = false
local hasCarryStarted = false
local lastCarryStartTime = 0
local wasAutoAttackEnabled = false
local wasBrutalAttackEnabled = false
local wasOneHitEnabled = false
local kebalTwistActive = false
local godModeConnection = nil
local isShootingTwist = false
local autoParryActive = false
local autoParryDistance = 10
local parryNoCooldownActive = false
local advancedRemoteSpyActive = false


local lastAssetLoadReset = tick()

task.spawn(function()
    task.spawn(function()
        local animations = ReplicatedStorage:WaitForChild("Animations", 999999)
        while true do
            if tick() - lastAssetLoadReset > 6 then
                if not animations:FindFirstChild("Melee") then
                    pcall(function()
                        local melee = Instance.new("Animation")
                        melee.Name = "Melee"
                        melee.AnimationId = "rbxassetid://0"
                        melee.Parent = animations
                        warn("[VD] Created dummy Melee animation due to timeout")
                    end)
                end
            end
            task.wait(1)
        end
    end)

    task.spawn(function()
        local camera = workspace.CurrentCamera or workspace:WaitForChild("Camera")
        while true do
            if tick() - lastAssetLoadReset > 6 then
                if not camera:FindFirstChild("VM") then
                    pcall(function()
                        local vm = Instance.new("Model")
                        vm.Name = "VM"
                        local hum = Instance.new("Humanoid", vm)
                        Instance.new("Animator", hum)
                        vm.Parent = camera
                        warn("[VD] Created dummy VM model due to timeout")
                    end)
                end
            end
            task.wait(1)
        end
    end)
end)

task.spawn(function()
    local animations = ReplicatedStorage:WaitForChild("Animations", 999999)
    animations.ChildAdded:Connect(function(child)
        if child.Name == "Melee" and child:IsA("Animation") and child.AnimationId ~= "rbxassetid://0" and child.AnimationId ~= "" then
            pcall(function()
                for _, v in ipairs(animations:GetChildren()) do
                    if v.Name == "Melee" and (v.AnimationId == "rbxassetid://0" or v.AnimationId == "") then
                        v:Destroy()
                        warn("[VD] Destroyed dummy Melee animation as real one loaded")
                    end
                end
            end)
        end
    end)

    local camera = workspace.CurrentCamera or workspace:WaitForChild("Camera")
    camera.ChildAdded:Connect(function(child)
        if child.Name == "VM" and child:IsA("Model") and (child:FindFirstChild("Head") or child:FindFirstChild("Torso") or child:FindFirstChildWhichIsA("BasePart")) then
            pcall(function()
                for _, v in ipairs(camera:GetChildren()) do
                    if v.Name == "VM" and not v:FindFirstChild("Head") and not v:FindFirstChild("Torso") and not v:FindFirstChildWhichIsA("BasePart") then
                        v:Destroy()
                        warn("[VD] Destroyed dummy VM model as real one loaded")
                    end
                end
            end)
        end
    end)
end)

local oldFireServer
if hookfunction and checkcaller then
    local dummyEvent = Instance.new("RemoteEvent")
    oldFireServer = hookfunction(dummyEvent.FireServer, newcclosure(function(self, ...)
        if not checkcaller() then
            if typeof(self) == "Instance" then
                local name = self.Name
                local args = {...}

                if name == "FreeTrap" then
                    warn("[VD TRAP TRACK] FreeTrap FireServer:", tostring(args[1]), tostring(args[2]))
                    if args[1] == "begin" then
                        getgenv().VDTrapSkillCheckActive = true
                        getgenv().VDTrapSkillCheckAt = tick()
                    elseif args[1] == "perfect" or args[1] == "good" or args[1] == "fail" or args[1] == "end" then
                        getgenv().VDTrapSkillCheckActive = false
                    end
                end
                
                if name == "Activate" and _G.VDInfFlashlight then
                    local s2, pName = pcall(function() return self.Parent.Name end)
                    if s2 and pName == "Flashlight" then
                        if args[2] == true then
                            _G.VDFlashlightIntendedState = true
                        elseif args[2] == false then
                            _G.VDFlashlightIntendedState = false
                        end
                    end
                end
                
                if name == "CarrySurvivorEvent" or name == "HookEvent" or name == "HookPhase" or name == "PlayAnimation" then
                    if _G.VDAutoCarryFailsafe and (autoAttackActive or _G.VDBrutalAttack or _G.VDOneHitAttack or killAllActive) and not isBusyWithSurvivor then
                        isBusyWithSurvivor = true
                        hasCarryStarted = false
                        lastCarryStartTime = tick()
                        if autoAttackActive then
                            wasAutoAttackEnabled = true
                            autoAttackActive = false
                        end
                        if _G.VDBrutalAttack then
                            wasBrutalAttackEnabled = true
                            _G.VDBrutalAttack = false
                        end
                        if _G.VDOneHitAttack then
                            wasOneHitEnabled = true
                            _G.VDOneHitAttack = false
                        end
                        if killAllActive then
                            wasKillAllEnabled = true
                            killAllActive = false
                        end
                        task.spawn(function()
                            if wasAutoAttackEnabled then 
                                UICommunicationEvent:Fire("SetAutoAttackState", false, true) 
                                Notify("Auto Attack", "Paused (Carrying)", 2)
                            end
                            if wasBrutalAttackEnabled then 
                                UICommunicationEvent:Fire("SetBrutalAttackState", false, true) 
                                Notify("Brutal Attack", "Paused (Carrying)", 2)
                            end
                            if wasOneHitEnabled then 
                                UICommunicationEvent:Fire("SetOneHitAttackState", false, true)
                                Notify("One Hit Attack", "Paused (Carrying)", 2)
                            end
                            if wasKillAllEnabled then
                                UICommunicationEvent:Fire("SetKillAllState", false, true)
                                Notify("Kill All", "Paused (Carrying)", 2)
                            end
                        end)
                    end
                elseif name == "HookEventsucceess" or name == "HookCommit" or name == "HookReject" or name == "UnhookSuccess" or name == "UnHookEvent" then
                    LogExploit("[VD DEBUG] Drop/Hook Success Event detected: " .. tostring(name) .. " wasAutoAttackEnabled: " .. tostring(wasAutoAttackEnabled) .. " wasBrutalAttackEnabled: " .. tostring(wasBrutalAttackEnabled))
                    if _G.VDAutoCarryFailsafe and (wasAutoAttackEnabled or wasBrutalAttackEnabled or wasOneHitEnabled or wasKillAllEnabled) then
                        local hadAuto = wasAutoAttackEnabled
                        local hadBrutal = wasBrutalAttackEnabled
                        local hadOneHit = wasOneHitEnabled
                        local hadKillAll = wasKillAllEnabled
                        wasAutoAttackEnabled = false
                        wasBrutalAttackEnabled = false
                        wasOneHitEnabled = false
                        wasKillAllEnabled = false
                        isBusyWithSurvivor = false 
                        hasCarryStarted = false
                        task.spawn(function()
                            if hadAuto then 
                                UICommunicationEvent:Fire("SetAutoAttackState", true, true) 
                                Notify("Auto Attack", "Resumed", 2)
                            end
                            if hadBrutal then 
                                UICommunicationEvent:Fire("SetBrutalAttackState", true, true) 
                                Notify("Brutal Attack", "Resumed", 2)
                            end
                            if hadOneHit then 
                                UICommunicationEvent:Fire("SetOneHitAttackState", true, true)
                                Notify("One Hit Attack", "Resumed", 2)
                            end
                            if hadKillAll then
                                UICommunicationEvent:Fire("SetKillAllState", true, true)
                                Notify("Kill All", "Resumed", 2)
                            end
                        end)
                        task.delay(1.5, function()
                            if hadAuto then autoAttackActive = true end
                            if hadBrutal then _G.VDBrutalAttack = true end
                            if hadOneHit then _G.VDOneHitAttack = true end
                            if hadKillAll then killAllActive = true end
                            LogExploit("[VD DEBUG] Attacks set back to true")
                        end)
                    else
                        task.delay(1.5, function() isBusyWithSurvivor = false end)
                    end
                elseif self.Parent and (self.Parent.Name == "Twist of Fate" or self.Parent.Name == "VisualizeBullet" or self.Parent.Name == "Fire") then
                    if (name == "Fire" or name == "VisualizeBullet") then
                        if aimbotActive then
                            local myChar = LocalPlayer.Character
                            if myChar and myChar:FindFirstChild("HumanoidRootPart") then
                                local myPos = myChar.HumanoidRootPart.Position
                                local closestPlayer = nil
                                local shortestDistance = math.huge
                                for _, p in ipairs(Players:GetPlayers()) do
                                    if p ~= LocalPlayer and p.Character and p.Character:FindFirstChild("HumanoidRootPart") and p.Character:FindFirstChild("Humanoid") and p.Character.Humanoid.Health > 0 then
                                        if p:GetAttribute("Role") == "Killer" then
                                            local pos = p.Character.HumanoidRootPart.Position
                                            local dist = (pos - myPos).Magnitude
                                            if dist < shortestDistance then
                                                shortestDistance = dist
                                                closestPlayer = p
                                            end
                                        end
                                    end
                                end
                                if closestPlayer and closestPlayer.Character then
                                    local targetPart = closestPlayer.Character:FindFirstChild("HumanoidRootPart")
                                    if targetPart then
                                        local targetPos = targetPart.Position
                                        
                                        local gunPos = myPos
                                        local gun = myChar:FindFirstChild("Twist of Fate") or myChar:FindFirstChildWhichIsA("Tool")
                                        if gun and gun:FindFirstChild("Handle") then gunPos = gun.Handle.Position end
                                        
                                        local direction = (targetPos - gunPos).Unit
                                        args[2] = direction
                                        
                                        return oldFireServer(self, unpack(args))
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
        return oldFireServer(self, ...)
    end))
end

activeCategoryName = "Killer"
MakeSection("KILLER ATTACKS")

autoAttackToggleObj = MakeToggle("AutoAttack", "Auto Attack", function(val)
    autoAttackActive = val
    if not val then wasAutoAttackEnabled = false end
end)

brutalAttackToggleObj = MakeToggle("BrutalAutoAttack", "Brutal Auto Attack (TP & Spam)", function(val)
    if not isBusyWithSurvivor then
        _G.VDBrutalAttack = val
    else
        wasBrutalAttackEnabled = val
    end
    if val then
        task.spawn(function()
            while _G.VDBrutalAttack or wasBrutalAttackEnabled do
                task.wait() 
                
                if not _G.VDBrutalAttack and wasBrutalAttackEnabled then
                    task.wait(0.5)
                    continue
                end
                pcall(function()
                    if isBusyWithSurvivor or isCarryingSurvivor() then return end
                    
                    local myChar = LocalPlayer.Character
                    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
                    if not myRoot then return end
                    
                    local closest = nil
                    local shortest = math.huge
                    
                    for _, p in ipairs(Players:GetPlayers()) do
                        if p ~= LocalPlayer and p.Team ~= LocalPlayer.Team and p.Character then
                            local root = p.Character:FindFirstChild("HumanoidRootPart")
                            local hum = p.Character:FindFirstChild("Humanoid")
                            local isDowned = hum and (hum.WalkSpeed < 8 or hum.PlatformStand)
                            if root and hum and hum.Health > 0 and not isDowned then
                                local dist = (root.Position - myRoot.Position).Magnitude
                                if dist < shortest and dist < 150 then 
                                    shortest = dist
                                    closest = p.Character
                                end
                            end
                        end
                    end
                    
                    if closest and closest:FindFirstChild("HumanoidRootPart") then
                        if shortest > 3 and not isCarryingSurvivor() then
                            myRoot.CFrame = closest.HumanoidRootPart.CFrame * CFrame.new(0, 0, 3)
                        end
                        
                        local tool = myChar:FindFirstChildOfClass("Tool")
                        if tool then
                            tool:Activate()
                        else
                            local remotes = ReplicatedStorage:FindFirstChild("Remotes")
                            if remotes and remotes:FindFirstChild("Attacks") then
                                local atk = remotes.Attacks:FindFirstChild("BasicAttack") or remotes.Attacks:FindFirstChild("Attack")
                                if atk then atk:FireServer() end
                            end
                        end
                    end
                end)
            end
        end)
    end
end)

oneHitAttackToggleObj = MakeToggle("OneHitAttack", "Auto Attack v2 (One Hit)", function(val)
    if not isBusyWithSurvivor then
        _G.VDOneHitAttack = val
    else
        wasOneHitEnabled = val
    end
    if val then
        task.spawn(function()
            while _G.VDOneHitAttack or wasOneHitEnabled do
                task.wait(0.1)
                if not _G.VDOneHitAttack and wasOneHitEnabled then
                    task.wait(0.5)
                    continue
                end
                pcall(function()
                    if isBusyWithSurvivor or isCarryingSurvivor() then return end
                    local myChar = LocalPlayer.Character
                    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
                    if not myRoot then return end
                    
                    local closest = nil
                    for _, p in ipairs(Players:GetPlayers()) do
                        if p ~= LocalPlayer and p.Team ~= LocalPlayer.Team and p.Character then
                            local root = p.Character:FindFirstChild("HumanoidRootPart")
                            local hum = p.Character:FindFirstChild("Humanoid")
                            local isDowned = hum and (hum.WalkSpeed < 8 or hum.PlatformStand)
                            if root and hum and hum.Health > 0 and not isDowned then
                                local dist = (root.Position - myRoot.Position).Magnitude
                                if dist <= 5 then
                                    closest = p.Character
                                    break
                                end
                            end
                        end
                    end
                    
                    if closest then
                        local remotes = ReplicatedStorage:FindFirstChild("Remotes")
                        if remotes then
                            local attacks = remotes:FindFirstChild("Attacks")
                            if attacks then
                                local atk = attacks:FindFirstChild("BasicAttack") or attacks:FindFirstChild("Attack")
                                if atk then 
                                    atk:FireServer()
                                    atk:FireServer()
                                    atk:FireServer()
                                    task.wait(2) 
                                end
                            end
                        end
                    end
                end)
            end
        end)
    end
end)

killAllToggleObj = MakeToggle("KillAll", "Kill All (Teleport & One Hit)", function(val)
    if not isBusyWithSurvivor then
        killAllActive = val
    else
        wasKillAllEnabled = val
    end
    if val then
        task.spawn(function()
            while killAllActive or wasKillAllEnabled do
                task.wait(0.2)
                if not killAllActive and wasKillAllEnabled then
                    task.wait(0.5)
                    continue
                end
                pcall(function()
                    if isBusyWithSurvivor or isCarryingSurvivor() then return end
                    local myChar = LocalPlayer.Character
                    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
                    if not myRoot then return end
                    
                    local targets = {}
                    for _, p in ipairs(Players:GetPlayers()) do
                        if p ~= LocalPlayer and p.Team ~= LocalPlayer.Team and p.Character then
                            local root = p.Character:FindFirstChild("HumanoidRootPart")
                            local hum = p.Character:FindFirstChild("Humanoid")
                            local isDowned = hum and (hum.WalkSpeed < 8 or hum.PlatformStand)
                            if root and hum and hum.Health > 0 and not isDowned then
                                table.insert(targets, p.Character)
                            end
                        end
                    end
                    
                    for _, char in ipairs(targets) do
                        if not killAllActive then break end
                        if isBusyWithSurvivor or isCarryingSurvivor() then break end
                        
                        local root = char:FindFirstChild("HumanoidRootPart")
                        local hum = char:FindFirstChild("Humanoid")
                        
                        local checkCount = 0
                        while root and hum and hum.Health > 0 and killAllActive and not (hum.WalkSpeed < 8 or hum.PlatformStand) and not isBusyWithSurvivor and not isCarryingSurvivor() and checkCount < 30 do
                            checkCount = checkCount + 1
                            
                            myRoot.CFrame = root.CFrame * CFrame.new(0, 0, 3)
                            
                            local tool = myChar:FindFirstChildOfClass("Tool")
                            if tool then
                                tool:Activate()
                            else
                                local remotes = ReplicatedStorage:FindFirstChild("Remotes")
                                local attacks = remotes and remotes:FindFirstChild("Attacks")
                                local atk = attacks and (attacks:FindFirstChild("BasicAttack") or attacks:FindFirstChild("Attack"))
                                if atk then
                                    atk:FireServer()
                                end
                            end
                            task.wait() 
                        end
                        
                        if hum and (hum.WalkSpeed < 8 or hum.PlatformStand) then
                            local carryRemotes = ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("Carry")
                            if carryRemotes then
                                local carryEvent = carryRemotes:FindFirstChild("CarrySurvivorEvent")
                                if carryEvent then
                                    myRoot.CFrame = CFrame.lookAt((root.CFrame * CFrame.new(0,0,1.5)).Position, root.Position)
                                    task.wait(0.2)
                                    carryEvent:FireServer(char)
                                    task.wait(0.5)
                                    
                                    local hooks = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Hooks")
                                    local bestPoint = nil
                                    local minDist = math.huge
                                    if hooks then
                                        for _, hookModel in ipairs(hooks:GetChildren()) do
                                            local pt = hookModel:FindFirstChild("HookPoint")
                                            if pt then
                                                local occupied = false
                                                for _, p in ipairs(game:GetService("Players"):GetPlayers()) do
                                                    if p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
                                                        if (p.Character.HumanoidRootPart.Position - pt.Position).Magnitude < 4 then
                                                            occupied = true
                                                            break
                                                        end
                                                    end
                                                end
                                                
                                                if not occupied then
                                                    local dist = (pt.Position - myRoot.Position).Magnitude
                                                    if dist < minDist then
                                                        minDist = dist
                                                        bestPoint = pt
                                                    end
                                                end
                                            end
                                        end
                                    end
                                    
                                    if bestPoint then
                                        myRoot.CFrame = CFrame.lookAt((bestPoint.CFrame * CFrame.new(0,0,1.5)).Position, bestPoint.Position)
                                        task.wait(0.2)
                                        local hookEvent = carryRemotes:FindFirstChild("HookEvent")
                                        if hookEvent then hookEvent:FireServer(bestPoint) end
                                        task.wait(0.2)
                                        local hookCommit = carryRemotes:FindFirstChild("HookCommit")
                                        if hookCommit then hookCommit:FireServer(bestPoint) end
                                        task.wait(0.5)
                                    end
                                end
                            end
                        end
                        task.wait(0.05)
                    end
                end)
            end
        end)
    end
end)

task.spawn(function()
    while true do
        task.wait(0.1) 
        if not _G.VDAutoCarryFailsafe then
            continue
        end
        if isBusyWithSurvivor then
            if not hasCarryStarted then
                if isCarryingSurvivor() then
                    hasCarryStarted = true
                    LogExploit("[VD DEBUG] Carry successfully started (Weld detected).")
                end
            else
                if not isCarryingSurvivor() then
                    LogExploit("[VD DEBUG] Carry interrupted (Weld lost). Instantly resetting state.")
                    isBusyWithSurvivor = false
                    hasCarryStarted = false
                    if wasAutoAttackEnabled then
                        wasAutoAttackEnabled = false
                        autoAttackActive = true
                        task.spawn(function()
                            UICommunicationEvent:Fire("SetAutoAttackState", true, true)
                            Notify("Auto Attack", "Resumed", 2)
                        end)
                    end
                    if wasBrutalAttackEnabled then
                        wasBrutalAttackEnabled = false
                        _G.VDBrutalAttack = true
                        task.spawn(function()
                            UICommunicationEvent:Fire("SetBrutalAttackState", true, true)
                            Notify("Brutal Attack", "Resumed", 2)
                        end)
                    end
                    if wasOneHitEnabled then
                        wasOneHitEnabled = false
                        _G.VDOneHitAttack = true
                        task.spawn(function()
                            UICommunicationEvent:Fire("SetOneHitAttackState", true, true)
                            Notify("One Hit Attack", "Resumed", 2)
                        end)
                    end
                    if wasKillAllEnabled then
                        wasKillAllEnabled = false
                        killAllActive = true
                        task.spawn(function()
                            UICommunicationEvent:Fire("SetKillAllState", true, true)
                            Notify("Kill All", "Resumed", 2)
                        end)
                    end
                end
            end
            
            if not hasCarryStarted and (tick() - lastCarryStartTime > 4) then
                LogExploit("[VD DEBUG] Failsafe triggered: No survivor weld found. Resetting state.")
                isBusyWithSurvivor = false
                hasCarryStarted = false
                if wasAutoAttackEnabled then
                    wasAutoAttackEnabled = false
                    autoAttackActive = true
                    task.spawn(function()
                        UICommunicationEvent:Fire("SetAutoAttackState", true, true)
                        Notify("Auto Attack", "Resumed (Failsafe)", 2)
                    end)
                end
                if wasBrutalAttackEnabled then
                    wasBrutalAttackEnabled = false
                    _G.VDBrutalAttack = true
                    task.spawn(function()
                        UICommunicationEvent:Fire("SetBrutalAttackState", true, true)
                        Notify("Brutal Attack", "Resumed (Failsafe)", 2)
                    end)
                end
                if wasOneHitEnabled then
                    wasOneHitEnabled = false
                    _G.VDOneHitAttack = true
                    task.spawn(function()
                        UICommunicationEvent:Fire("SetOneHitAttackState", true, true)
                        Notify("One Hit Attack", "Resumed (Failsafe)", 2)
                    end)
                end
                if wasKillAllEnabled then
                    wasKillAllEnabled = false
                    killAllActive = true
                    task.spawn(function()
                        UICommunicationEvent:Fire("SetKillAllState", true, true)
                        Notify("Kill All", "Resumed (Failsafe)", 2)
                    end)
                end
            end
        end
        if autoAttackActive then
            pcall(function()
                if isBusyWithSurvivor or isCarryingSurvivor() then return end
                local myRoot = LocalPlayer.Character and getRoot(LocalPlayer.Character)
                if not myRoot then return end
                local targetInRange = false
                for _, p in ipairs(Players:GetPlayers()) do
                    if p ~= LocalPlayer and p.Character and getRoot(p.Character) then
                        if p.Team ~= LocalPlayer.Team then
                            local hum = p.Character:FindFirstChildOfClass("Humanoid")
                            local isDowned = hum and (hum.WalkSpeed < 8 or hum.PlatformStand)
                            if not isDowned then
                                local d = (getRoot(p.Character).Position - myRoot.Position).Magnitude
                                if d <= 5 then
                                    targetInRange = true
                                    break
                                end
                            end
                        end
                    end
                end
                if targetInRange then
                    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
                    if remotes then
                        local attacks = remotes:FindFirstChild("Attacks")
                        if attacks then
                            local atk = attacks:FindFirstChild("BasicAttack") or attacks:FindFirstChild("Attack")
                            if atk then 
                                atk:FireServer() 
                                task.wait(3.5) 
                            end
                        end
                    end
                end
            end)
        end
    end
end)

activeCategoryName = "Visual"
MakeSection("VISUAL")

MakeToggle("MaxZoomViolence", "Max Zoom", function(val)
    if toggleMaxZoom then
        toggleMaxZoom(val)
    end
end)

MakeToggle("Fullbright", "Fullbright", function(val)
    if toggleFullbright then
        toggleFullbright(val)
    end
end)

-- Rebuilt Anti-Lag (FPS Boost): Lightweight, Event-Driven, Safe for Gameplay Visibility
local vdAntiLagActive = false
local vdAntiLagConns = {}
local vdAntiLagSaved = {
    lighting = nil,
    terrain = nil,
    postEffects = {},
    particles = {},
    parts = {},
    hudGuis = {},
    cloths = {},
}

local function vdOptimizeInstance(inst)
    if not vdAntiLagActive or not inst then return end
    if inst:IsA("BasePart") then
        if vdAntiLagSaved.parts[inst] == nil then
            vdAntiLagSaved.parts[inst] = {
                CastShadow = inst.CastShadow,
                Reflectance = inst.Reflectance,
            }
        end
        pcall(function()
            inst.CastShadow = false
            inst.Reflectance = 0
            if inst:IsA("MeshPart") then
                pcall(function() inst.RenderFidelity = Enum.RenderFidelity.Performance end)
            end
        end)
    elseif inst:IsA("ParticleEmitter") or inst:IsA("Trail") or inst:IsA("Smoke") or inst:IsA("Fire") or inst:IsA("Sparkles") or inst:IsA("Beam") then
        if vdAntiLagSaved.particles[inst] == nil then
            vdAntiLagSaved.particles[inst] = inst.Enabled
        end
        pcall(function() inst.Enabled = false end)
    elseif inst:IsA("Clothing") then
        -- Leave Clothing intact so character models stay recognizable
    elseif inst:IsA("SpringConstraint") or inst:IsA("BallSocketConstraint") or inst:IsA("RopeConstraint") then
        local nm = string.lower(inst.Name)
        if string.find(nm, "cloth", 1, true) or string.find(nm, "ragdoll", 1, true) or string.find(nm, "cape", 1, true) or string.find(nm, "skirt", 1, true) then
            if vdAntiLagSaved.cloths[inst] == nil then
                vdAntiLagSaved.cloths[inst] = inst.Enabled
            end
            pcall(function() inst.Enabled = false end)
        end
    end
end

local function vdSetHudOverlays(disable)
    local pgui = LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if not pgui then return end
    local overlayKeywords = {"filmgrain", "film grain", "grain", "blood", "vignette", "bloodhud", "bloodoverlay"}
    for _, obj in ipairs(pgui:GetDescendants()) do
        local nm = string.lower(obj.Name)
        local isOverlay = false
        for _, kw in ipairs(overlayKeywords) do
            if string.find(nm, kw, 1, true) then
                isOverlay = true
                break
            end
        end
        if isOverlay and (obj:IsA("GuiObject") or obj:IsA("ScreenGui")) then
            if disable then
                if vdAntiLagSaved.hudGuis[obj] == nil then
                    if obj:IsA("ScreenGui") then
                        vdAntiLagSaved.hudGuis[obj] = obj.Enabled
                    else
                        vdAntiLagSaved.hudGuis[obj] = obj.Visible
                    end
                end
                pcall(function()
                    if obj:IsA("ScreenGui") then obj.Enabled = false else obj.Visible = false end
                end)
            else
                local orig = vdAntiLagSaved.hudGuis[obj]
                if orig ~= nil then
                    pcall(function()
                        if obj:IsA("ScreenGui") then obj.Enabled = orig else obj.Visible = orig end
                    end)
                end
            end
        end
    end
    -- Also toggle common game settings attributes / values if present
    for _, container in ipairs({LocalPlayer, pgui}) do
        if container then
            for _, settingName in ipairs({"FilmGrain", "Film Grain", "BloodOnHUD", "BloodHUD", "ClothRagdoll", "ClothPhysics"}) do
                pcall(function()
                    if disable then
                        if container:GetAttribute(settingName) == true then
                            container:SetAttribute(settingName, false)
                        end
                        local child = container:FindFirstChild(settingName, true)
                        if child and child:IsA("BoolValue") and child.Value == true then
                            child.Value = false
                        end
                    end
                end)
            end
        end
    end
end

local function applyVDAntiLag()
    vdAntiLagActive = true
    local l = game:GetService("Lighting")
    local t = workspace.Terrain

    if not vdAntiLagSaved.lighting then
        vdAntiLagSaved.lighting = {
            GlobalShadows = l.GlobalShadows,
            EnvironmentDiffuseScale = l.EnvironmentDiffuseScale,
            EnvironmentSpecularScale = l.EnvironmentSpecularScale,
            FogEnd = l.FogEnd,
        }
    end
    -- Remove dynamic shadows & enable light graphics without darkening the map
    pcall(function()
        l.GlobalShadows = false
        l.EnvironmentDiffuseScale = 0.5
        l.EnvironmentSpecularScale = 0
        pcall(function() sethiddenproperty(l, "Technology", Enum.Technology.Compatibility) end)
    end)

    for _, v in ipairs(l:GetDescendants()) do
        if v:IsA("PostEffect") or v:IsA("BloomEffect") or v:IsA("BlurEffect") or v:IsA("SunRaysEffect") or v:IsA("DepthOfFieldEffect") then
            if vdAntiLagSaved.postEffects[v] == nil then
                vdAntiLagSaved.postEffects[v] = v.Enabled
            end
            pcall(function() v.Enabled = false end)
        elseif v:IsA("Atmosphere") then
            if vdAntiLagSaved.postEffects[v] == nil then
                vdAntiLagSaved.postEffects[v] = v.Density
            end
            pcall(function() v.Density = 0 end)
        end
    end

    if t then
        if not vdAntiLagSaved.terrain then
            vdAntiLagSaved.terrain = {
                WaterWaveSize = t.WaterWaveSize,
                WaterWaveSpeed = t.WaterWaveSpeed,
                WaterReflectance = t.WaterReflectance,
            }
        end
        pcall(function()
            t.WaterWaveSize = 0
            t.WaterWaveSpeed = 0
            t.WaterReflectance = 0
            pcall(function() sethiddenproperty(t, "Decoration", false) end)
        end)
    end

    pcall(function()
        settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
    end)

    -- Disable Film Grain, Blood on HUD & Cloth Ragdoll settings
    pcall(function() vdSetHudOverlays(true) end)

    -- One-time lightweight chunked pass over existing workspace descendants
    task.spawn(function()
        local count = 0
        for _, inst in ipairs(workspace:GetDescendants()) do
            if not vdAntiLagActive then break end
            vdOptimizeInstance(inst)
            count = count + 1
            if count % 400 == 0 then
                task.wait()
            end
        end
    end)

    -- Event-driven for newly spawned objects (0 idle CPU!)
    for _, c in ipairs(vdAntiLagConns) do pcall(function() c:Disconnect() end) end
    vdAntiLagConns = {}
    table.insert(vdAntiLagConns, workspace.DescendantAdded:Connect(function(inst)
        if vdAntiLagActive then
            vdOptimizeInstance(inst)
        end
    end))
    local pgui = LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if pgui then
        table.insert(vdAntiLagConns, pgui.DescendantAdded:Connect(function(inst)
            if vdAntiLagActive then
                local nm = string.lower(inst.Name)
                if string.find(nm, "grain", 1, true) or string.find(nm, "blood", 1, true) or string.find(nm, "vignette", 1, true) then
                    pcall(function()
                        if inst:IsA("ScreenGui") then inst.Enabled = false
                        elseif inst:IsA("GuiObject") then inst.Visible = false end
                    end)
                end
            end
        end))
    end
end

local function resetVDAntiLag()
    vdAntiLagActive = false
    for _, c in ipairs(vdAntiLagConns) do pcall(function() c:Disconnect() end) end
    vdAntiLagConns = {}

    local l = game:GetService("Lighting")
    if vdAntiLagSaved.lighting then
        pcall(function()
            l.GlobalShadows = vdAntiLagSaved.lighting.GlobalShadows
            l.EnvironmentDiffuseScale = vdAntiLagSaved.lighting.EnvironmentDiffuseScale
            l.EnvironmentSpecularScale = vdAntiLagSaved.lighting.EnvironmentSpecularScale
            l.FogEnd = vdAntiLagSaved.lighting.FogEnd
        end)
        vdAntiLagSaved.lighting = nil
    end
    for obj, orig in pairs(vdAntiLagSaved.postEffects) do
        if obj and obj.Parent then
            pcall(function()
                if obj:IsA("Atmosphere") then obj.Density = orig else obj.Enabled = orig end
            end)
        end
    end
    table.clear(vdAntiLagSaved.postEffects)

    local t = workspace.Terrain
    if t and vdAntiLagSaved.terrain then
        pcall(function()
            t.WaterWaveSize = vdAntiLagSaved.terrain.WaterWaveSize
            t.WaterWaveSpeed = vdAntiLagSaved.terrain.WaterWaveSpeed
            t.WaterReflectance = vdAntiLagSaved.terrain.WaterReflectance
        end)
        vdAntiLagSaved.terrain = nil
    end

    for inst, orig in pairs(vdAntiLagSaved.particles) do
        if inst and inst.Parent then
            pcall(function() inst.Enabled = orig end)
        end
    end
    table.clear(vdAntiLagSaved.particles)

    for inst, orig in pairs(vdAntiLagSaved.cloths) do
        if inst and inst.Parent then
            pcall(function() inst.Enabled = orig end)
        end
    end
    table.clear(vdAntiLagSaved.cloths)

    for inst, orig in pairs(vdAntiLagSaved.parts) do
        if inst and inst.Parent then
            pcall(function()
                inst.CastShadow = orig.CastShadow
                inst.Reflectance = orig.Reflectance
            end)
        end
    end
    table.clear(vdAntiLagSaved.parts)

    pcall(function() vdSetHudOverlays(false) end)
    table.clear(vdAntiLagSaved.hudGuis)

    pcall(function()
        settings().Rendering.QualityLevel = Enum.QualityLevel.Automatic
    end)
end

MakeToggle("AntiLagFPSBoost", "Anti-Lag (FPS Boost)", function(val)
    if val then
        applyVDAntiLag()
    else
        resetVDAntiLag()
    end
end)

local function vdRefreshCharacter(keepPosition)
    if keepPosition == nil then keepPosition = true end
    local plr = Players.LocalPlayer
    if not plr then return end
    local char = plr.Character
    if not char then return end
    local savedCFrame = nil
    if keepPosition then
        pcall(function() savedCFrame = char:GetPivot() end)
    end
    local hum = char:FindFirstChild("Humanoid")
    if hum then
        hum.Health = 0
    elseif char:FindFirstChild("HumanoidRootPart") then
        char.HumanoidRootPart:Destroy()
    end
    if keepPosition and savedCFrame then
        local newChar = plr.CharacterAdded:Wait()
        local hrp = newChar:WaitForChild("HumanoidRootPart", 5)
        if hrp then
            task.wait(0.3)
            pcall(function() newChar:PivotTo(savedCFrame) end)
        end
    end
end

MakeButton("Refresh Character", function()
    task.spawn(vdRefreshCharacter, true)
end)

activeCategoryName = "Survivor"
MakeSection("SURVIVOR & PARRY")

MakeToggle("AutoDagger", "Auto Dagger (Parry)", function(val)
    autoParryActive = val
end)

local autoSquatActive = false
local autoSquatDuration = 1.5
MakeToggle("AutoSquat", "Auto Squat (Abyss Slash)", function(val)
    autoSquatActive = val
end)

MakeSlider("Squat Duration (detik)", 0.5, 5.0, autoSquatDuration, function(val)
    autoSquatDuration = val
end, 1)

MakeSlider("Dagger Range (studs)", 5, 30, autoParryDistance or 10, function(val)
    autoParryDistance = val
end)

task.spawn(function()
    local lastDaggerTime = 0
    local lastSquatTime = 0
    local squatAnimIds = {
        -- Abysswalker slash (pindah dari Auto Parry ke Auto Squat)
        ["109126228335696"] = true, -- slashvm
        ["100014992013740"] = true, -- slash
    }
    local attackAnimIds = {
        -- Slasher
        ["138606330835999"] = true, -- lungeholdvm
        ["132549827448757"] = true, -- attackvm
        ["129626174716003"] = true, -- lungehold
        ["113691709436161"] = true, -- attack
        -- Stalker
        ["137220187658475"] = false, -- swingvm (excluded)
        ["81738387616645"]  = false, -- modeswingvm (excluded)
        ["129895082621579"] = true, -- lungeholdvm
        ["131407533879449"] = true, -- modelungeholdvm
        ["117042998468241"] = true, -- lungehold
        ["133963973694098"] = true, -- attack
        -- Veil
        ["84926129581106"]  = true, -- lungehold
        ["81963230963908"]  = true, -- attack
        ["80411309607666"]  = true, -- slash
        ["123782306962803"] = true, -- lungeholdvm
        ["111427918159250"] = true, -- attackvm
        ["120621048678101"] = true, -- spearlungevm
        -- Killer (Frenzy)
        ["113499071528107"] = true, -- lungeholdvm
        ["138125499040825"] = true, -- attackvm
        ["128387952281975"] = true, -- frenzyattackvm
        ["93902163029544"]  = true, -- lungehold
        ["104540716539347"] = true, -- frenzylungehold
        ["75618342544502"]  = true, -- attack
        ["79310600168078"]  = true, -- attackfr
        -- Hidden
        ["73426590603915"]  = true, -- lungeholdvm
        ["106987488279654"] = true, -- attackvm
        ["113255068724446"] = true, -- lungehold
        ["74968262036854"]  = true, -- attack
        ["82666958311998"]  = true, -- attackfr
        -- Abysswalker
        ["106859061030976"] = true,  -- lungeholdvm
        ["109975707842369"] = true,  -- attackvm
        ["109126228335696"] = false, -- slashvm (pindah ke Auto Squat)
        ["125430111937587"] = true,  -- lungehold
        ["101636125032002"] = true,  -- attack
        ["77081789642514"]  = true,  -- attack2
        ["100014992013740"] = false, -- slash (pindah ke Auto Squat)
        -- Masked
        ["105374834496520"] = true, -- lungehold
        ["111920872708571"] = true, -- attack
        ["138720291317243"] = true, -- lungeholdtony / attacktony
        ["115244153053858"] = true, -- lungeholdcobra
        ["130593238885843"] = true, -- attackcobra
        ["117070354890871"] = true, -- lungeholdalex
        ["106871536134254"] = true, -- attackalex
        ["109402730355822"] = true, -- attackalexdone
        -- Cure
        ["111471189402744"] = true, -- lungeholdvm
        ["137097981510865"] = true, -- attackvm
        ["135002183282873"] = true, -- lungehold
        ["121216847022485"] = true, -- attack
        -- Butcher
        ["81877269249538"]  = true, -- lungeholdvm
        ["81642897917718"]  = true, -- attackvm
        ["127417297154354"] = true, -- lungehold
        ["83333467665074"]  = true, -- attack
    }
    local attackKeywords = {"attack", "lungehold", "lunge", "hit", "m1", "stab", "strike", "melee", "chop", "kill"}
    local function isKillerPlayingAnimSet(killerHum, animSet)
        local animator = killerHum:FindFirstChildOfClass("Animator") or killerHum
        for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
            local animId = track.Animation and tostring(track.Animation.AnimationId or "") or ""
            local numId = string.match(animId, "%d+")
            if numId and animSet[numId] == true then
                return true
            end
        end
        return false
    end
    local function isKillerAttacking(killerChar, killerHum)
        local animator = killerHum:FindFirstChildOfClass("Animator") or killerHum
        for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
            local animId = track.Animation and tostring(track.Animation.AnimationId or "") or ""
            local numId = string.match(animId, "%d+")
            if numId then
                if attackAnimIds[numId] == false then
                    continue
                elseif attackAnimIds[numId] == true then
                    return true
                end
            end
            local tName = string.lower(tostring(track.Name or ""))
            local aName = string.lower(tostring((track.Animation and track.Animation.Name) or ""))
            for _, kw in ipairs(attackKeywords) do
                if string.find(tName, kw, 1, true) or string.find(aName, kw, 1, true) then
                    return true
                end
            end
        end
        return false
    end

    local parryRing = nil
    local function updateParryRing(show, rootPos, radius)
        if not show or not rootPos then
            if parryRing then
                pcall(function() parryRing:Destroy() end)
                parryRing = nil
            end
            return
        end
        if not parryRing or not parryRing.Parent then
            parryRing = Instance.new("CylinderHandleAdornment")
            parryRing.Name = "PIXECUTE_ParryRing"
            parryRing.Adornee = Workspace.Terrain
            parryRing.AlwaysOnTop = true
            parryRing.ZIndex = 5
            parryRing.Color3 = Color3.fromRGB(0, 255, 140)
            parryRing.Transparency = 0.35
            parryRing.Height = 0.15
            parryRing.Parent = Workspace.Terrain
        end
        parryRing.Radius = radius
        parryRing.InnerRadius = math.max(0.1, radius - 0.35)
        parryRing.CFrame = CFrame.new(rootPos - Vector3.new(0, 2.5, 0)) * CFrame.Angles(math.rad(90), 0, 0)
    end

    while true do
        task.wait(0.03)
        if autoParryActive or autoSquatActive then
            pcall(function()
                local myChar = LocalPlayer.Character
                local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
                local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
                if not myRoot or not myHum or myHum.Health <= 0 then
                    updateParryRing(false)
                    return
                end

                updateParryRing(true, myRoot.Position, autoParryDistance)

                local now = os.clock()
                local canParry = autoParryActive and (now - lastDaggerTime >= 1.0)
                local canSquat = autoSquatActive and (now - lastSquatTime >= math.max(0.8, autoSquatDuration + 0.1))
                if not canParry and not canSquat then return end

                for _, p in ipairs(Players:GetPlayers()) do
                    if p ~= LocalPlayer and (p:GetAttribute("Role") == "Killer" or (p.Team and p.Team.Name == "Killer")) then
                        local kChar = p.Character
                        local kRoot = kChar and kChar:FindFirstChild("HumanoidRootPart")
                        local kHum = kChar and kChar:FindFirstChildOfClass("Humanoid")
                        if kRoot and kHum and kHum.Health > 0 then
                            local dist = (kRoot.Position - myRoot.Position).Magnitude
                            if dist <= autoParryDistance then
                                if canSquat and isKillerPlayingAnimSet(kHum, squatAnimIds) then
                                    lastSquatTime = now
                                    local vim = game:GetService("VirtualInputManager")
                                    vim:SendKeyEvent(true, Enum.KeyCode.LeftControl, false, game)
                                    task.delay(autoSquatDuration, function()
                                        pcall(function()
                                            vim:SendKeyEvent(false, Enum.KeyCode.LeftControl, false, game)
                                        end)
                                    end)
                                    break
                                elseif canParry and isKillerAttacking(kChar, kHum) then
                                    local dagger = myChar:FindFirstChild("Parrying Dagger") or (LocalPlayer:FindFirstChild("Backpack") and LocalPlayer.Backpack:FindFirstChild("Parrying Dagger"))
                                    if dagger then
                                        lastDaggerTime = now
                                        if dagger.Parent ~= myChar then
                                            myHum:EquipTool(dagger)
                                            task.wait(0.03)
                                        end
                                        local vim = game:GetService("VirtualInputManager")
                                        local mPos = UserInputService:GetMouseLocation()
                                        vim:SendMouseButtonEvent(mPos.X, mPos.Y, 1, true, game, 0)
                                        task.delay(0.05, function()
                                            pcall(function()
                                                local curPos = UserInputService:GetMouseLocation()
                                                vim:SendMouseButtonEvent(curPos.X, curPos.Y, 1, false, game, 0)
                                            end)
                                        end)
                                    end
                                    break
                                end
                            end
                        end
                    end
                end
            end)
        else
            updateParryRing(false)
        end
    end
end)

activeCategoryName = "Killer"
MakeSection("KILLER FEATURES")

MakeToggle("AutoCarryFailsafe", "Auto Carry Failsafe (Killer)", function(val)
    _G.VDAutoCarryFailsafe = val
end)

activeCategoryName = "Teleport"
MakeSection("TELEPORTATION")

MakeButton("TP to Closest Generator", function()
    local closest, cDist = nil, math.huge
    local root = LocalPlayer.Character and getRoot(LocalPlayer.Character)
    if not root then Notify("Teleport", "No character found", 2) return end

    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj.Name == "Generator" and obj:IsA("Model") then
            local prog = obj:GetAttribute("RepairProgress") or obj:GetAttribute("Progress") or 0
            local pct = math.floor(prog > 1 and prog or (prog * 100))
            if pct < 100 then
                local part = obj:FindFirstChild("Main") or obj:FindFirstChildWhichIsA("BasePart")
                if part then
                    local d = (root.Position - part.Position).Magnitude
                    if d < cDist then cDist = d; closest = part end
                end
            end
        end
    end

    if closest then
        root.CFrame = closest.CFrame * CFrame.new(0, 5, 3)
        Notify("Teleport", "Moved to closest generator (" .. math.floor(cDist) .. "m)", 3)
    else
        Notify("Teleport", "No incomplete generators found", 2)
    end
end)

MakeToggle("AutoSelfGen", "Auto Self Gen", function(val)
    _G.VDAutoSelfGen = val
    if val then
        task.spawn(function()
            while _G.VDAutoSelfGen do
                task.wait(1)
                pcall(function()
                    local lp = game:GetService("Players").LocalPlayer
                    local root = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
                    if not root then return end

                    local killerPos = getKillerPosition()
                    if killerPos then
                        local distToKiller = (root.Position - killerPos).Magnitude
                        if distToKiller < 70 then
                            local isWorking = false
                            
                            for _, obj in ipairs(workspace:GetDescendants()) do
                                if obj.Name == "Generator" and obj:IsA("Model") then
                                    local part = obj:FindFirstChild("Main") or obj:FindFirstChildWhichIsA("BasePart")
                                    if part and (root.Position - part.Position).Magnitude < 20 and root.Anchored then
                                        isWorking = true
                                        break
                                    end
                                end
                            end

                            if isWorking then
                                local targetGen = nil
                                local maxDistFromKiller = -1

                                for _, obj in ipairs(workspace:GetDescendants()) do
                                    if obj.Name == "Generator" and obj:IsA("Model") then
                                        local prog = obj:GetAttribute("RepairProgress") or obj:GetAttribute("Progress") or 0
                                        local pct = math.floor(prog > 1 and prog or (prog * 100))
                                        if pct < 100 then
                                            local part = obj:FindFirstChild("Main") or obj:FindFirstChildWhichIsA("BasePart")
                                            if part then
                                                local d = (part.Position - killerPos).Magnitude
                                                if d > maxDistFromKiller then
                                                    maxDistFromKiller = d
                                                    targetGen = part
                                                end
                                            end
                                        end
                                    end
                                end

                                if targetGen then
                                    if _G.VDLockOwner == "Self" and _G.VDLockTime and (tick() - _G.VDLockTime) < 4 then return end
                                    _G.VDLockTime = tick()
                                    _G.VDLockOwner = "Self"
                                    
                                    if root then root.Anchored = false end
                                    pcall(function() 
                                        local vim = game:GetService("VirtualInputManager")
                                        vim:SendKeyEvent(true, Enum.KeyCode.W, false, game) 
                                        task.wait(0.05) 
                                        vim:SendKeyEvent(false, Enum.KeyCode.W, false, game) 
                                    end)
                                    
                                    local safeCF = targetGen.CFrame * CFrame.new(0, 5, 3)
                                    local params = RaycastParams.new()
                                    params.FilterType = Enum.RaycastFilterType.Exclude
                                    params.FilterDescendantsInstances = {lp.Character, targetGen.Parent}
                                    
                                    local offsets = { CFrame.new(0, 0, 3), CFrame.new(0, 0, -3), CFrame.new(3, 0, 0), CFrame.new(-3, 0, 0) }
                                    for _, offset in ipairs(offsets) do
                                        local checkCF = targetGen.CFrame * offset
                                        local origin = targetGen.Position
                                        local dir = (checkCF.Position - origin)
                                        local hit = workspace:Raycast(origin, dir, params)
                                        if not hit or not hit.Instance.CanCollide then
                                            safeCF = checkCF * CFrame.new(0, 3, 0)
                                            break
                                        end
                                    end
                                    
                                    root.CFrame = safeCF
                                    if Notify then Notify("Auto Self Gen", "Killer near! Teleported to safe far generator.", 3) end
                                    task.wait(3)
                                    _G.VDLockOwner = nil
                                end
                            end
                        end
                    end
                end)
            end
        end)
    end
end)

MakeToggle("AutoFarmGen", "Auto Farm Gen", function(val)
    _G.VDAutoFarmGen = val
    if val then
        task.spawn(function()
            while _G.VDAutoFarmGen do
                task.wait(1.5)
                pcall(function()
                    local lp = game:GetService("Players").LocalPlayer
                    local root = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
                    if not root then return end

                    -- Check if we are currently near an INCOMPLETE gen
                    local currentIncompleteGen = nil
                    for _, obj in ipairs(workspace:GetDescendants()) do
                        if obj.Name == "Generator" and obj:IsA("Model") then
                            local prog = obj:GetAttribute("RepairProgress") or obj:GetAttribute("Progress") or 0
                            local pct = math.floor(prog > 1 and prog or (prog * 100))
                            if pct < 100 then
                                local part = obj:FindFirstChild("Main") or obj:FindFirstChildWhichIsA("BasePart")
                                if part and (root.Position - part.Position).Magnitude < 18 then
                                    currentIncompleteGen = obj
                                    break
                                end
                            end
                        end
                    end

                    -- If not near an incomplete gen (e.g. current gen just hit 100%), find a new one!
                    if not currentIncompleteGen then
                        local killerPos = getKillerPosition()
                        local targetGen = nil
                        local maxDistFromKiller = -1

                        for _, obj in ipairs(workspace:GetDescendants()) do
                            if obj.Name == "Generator" and obj:IsA("Model") then
                                local prog = obj:GetAttribute("RepairProgress") or obj:GetAttribute("Progress") or 0
                                local pct = math.floor(prog > 1 and prog or (prog * 100))
                                if pct < 100 then
                                    local part = obj:FindFirstChild("Main") or obj:FindFirstChildWhichIsA("BasePart")
                                    if part then
                                        -- If killer exists, prioritize furthest. Otherwise just pick any.
                                        local d = killerPos and (part.Position - killerPos).Magnitude or math.random(1, 100)
                                        if d > maxDistFromKiller then
                                            maxDistFromKiller = d
                                            targetGen = part
                                        end
                                    end
                                end
                            end
                        end

                        if targetGen then
                            if _G.VDLockTime and (tick() - _G.VDLockTime) < 4 then return end
                            _G.VDLockTime = tick()
                            _G.VDLockOwner = "Farm"
                            
                            if root.Anchored then root.Anchored = false end
                            pcall(function() 
                                local vim = game:GetService("VirtualInputManager")
                                vim:SendKeyEvent(true, Enum.KeyCode.W, false, game) 
                                task.wait(0.05) 
                                vim:SendKeyEvent(false, Enum.KeyCode.W, false, game) 
                            end)
                            
                            local safeCF = targetGen.CFrame * CFrame.new(0, 5, 3)
                            local params = RaycastParams.new()
                            params.FilterType = Enum.RaycastFilterType.Exclude
                            params.FilterDescendantsInstances = {lp.Character, targetGen.Parent}
                            
                            local offsets = { CFrame.new(0, 0, 3), CFrame.new(0, 0, -3), CFrame.new(3, 0, 0), CFrame.new(-3, 0, 0) }
                            for _, offset in ipairs(offsets) do
                                local checkCF = targetGen.CFrame * offset
                                local origin = targetGen.Position
                                local dir = (checkCF.Position - origin)
                                local hit = workspace:Raycast(origin, dir, params)
                                if not hit or not hit.Instance.CanCollide then
                                    safeCF = checkCF * CFrame.new(0, 3, 0)
                                    break
                                end
                            end
                            
                            root.CFrame = safeCF
                            if Notify then Notify("Auto Farm Gen", "Moved to new incomplete Gen!", 2) end
                            task.wait(3)
                            if _G.VDLockOwner == "Farm" then _G.VDLockOwner = nil end
                        end
                    end
                end)
            end
        end)
    end
end)

MakeButton("Instant Escape", function()
    local root = LocalPlayer.Character and getRoot(LocalPlayer.Character)
    if not root then Notify("Teleport", "No character found", 2) return end

    local map = workspace:FindFirstChild("Map")
    local searchFolder = map or workspace
    local targetPart = nil
    local lowestY = math.huge
    
    for _, obj in ipairs(searchFolder:GetDescendants()) do
        if obj:IsA("BasePart") then
            local nameLower = string.lower(obj.Name)
            if nameLower == "fininhsline" or nameLower == "fininshline" or nameLower == "finishline" or nameLower == "fininshilne" then
                if obj.Position.Y < lowestY then
                    lowestY = obj.Position.Y
                    targetPart = obj
                end
            end
        end
    end

    if targetPart then
        if root then root.Anchored = false end
        root.CFrame = targetPart.CFrame * CFrame.new(0, 2, 0)
        pcall(function()
            if firetouchinterest then
                firetouchinterest(root, targetPart, 0)
                task.wait(0.1)
                firetouchinterest(root, targetPart, 1)
            end
        end)
        Notify("Teleport", "Teleported to escape line!", 3)
    else
        Notify("Teleport", "Escape line (Fininhsline) not found", 2)
    end
end)

MakeButton("TP to Left Portal Gate", function()
    local root = LocalPlayer.Character and getRoot(LocalPlayer.Character)
    if not root then Notify("Teleport", "No character found", 2) return end

    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj.Name == "Gate" and obj:IsA("Model") then
            local leftGate = obj:FindFirstChild("LeftGate")
            if leftGate and leftGate:IsA("BasePart") then
                root.CFrame = leftGate.CFrame * CFrame.new(0, 3, 0)
                Notify("Teleport", "Moved to Left Portal Gate", 3)
                return
            end
        end
    end
    Notify("Teleport", "Left Portal Gate not found", 2)
end)

MakeButton("TP to Right Portal Gate", function()
    local root = LocalPlayer.Character and getRoot(LocalPlayer.Character)
    if not root then Notify("Teleport", "No character found", 2) return end

    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj.Name == "Gate" and obj:IsA("Model") then
            local rightGate = obj:FindFirstChild("RightGate")
            if rightGate and rightGate:IsA("BasePart") then
                root.CFrame = rightGate.CFrame * CFrame.new(0, 3, 0)
                Notify("Teleport", "Moved to Right Portal Gate", 3)
                return
            end
        end
    end
    Notify("Teleport", "Right Portal Gate not found", 2)
end)

MakeButton("TP to Gate (Furthest from Killer)", function()
    local root = LocalPlayer.Character and getRoot(LocalPlayer.Character)
    if not root then Notify("Teleport", "No character found", 2) return end

    local gatePoints = getGatePoints()
    if #gatePoints == 0 then
        Notify("Teleport", "No gate points found", 2)
        return
    end

    local killerPos = getKillerPosition()
    local targetGate = nil
    
    if killerPos then
        local maxDist = -1
        for _, g in ipairs(gatePoints) do
            local dist = (g.Position - killerPos).Magnitude
            if dist > maxDist then
                maxDist = dist
                targetGate = g
            end
        end
    else
        targetGate = gatePoints[math.random(1, #gatePoints)]
        Notify("Teleport", "Killer not found, teleported to random gate point", 3)
    end

    if targetGate then
        root.CFrame = targetGate.CFrame * CFrame.new(0, 3, 0)
        if killerPos then
            local dist = (targetGate.Position - killerPos).Magnitude
            Notify("Teleport", "Teleported to furthest gate (" .. math.floor(dist) .. "m from Killer)", 3)
        end
    end
end)

MakeButton("Safe TP to Generator (Tween)", function()
    local closest, cDist = nil, math.huge
    local root = LocalPlayer.Character and getRoot(LocalPlayer.Character)
    if not root then Notify("Teleport", "No character found", 2) return end

    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj.Name == "Generator" and obj:IsA("Model") then
            local prog = obj:GetAttribute("RepairProgress") or obj:GetAttribute("Progress") or 0
            local pct = math.floor(prog > 1 and prog or (prog * 100))
            if pct < 100 then
                local part = obj:FindFirstChild("Main") or obj:FindFirstChildWhichIsA("BasePart")
                if part then
                    local d = (root.Position - part.Position).Magnitude
                    if d < cDist then cDist = d; closest = part end
                end
            end
        end
    end

    if closest then
        local targetCF = closest.CFrame * CFrame.new(0, 3, 3)
        local speed = 80          local duration = math.min(cDist / speed, 10)  
        Notify("Safe TP", "Tweening to generator... (" .. string.format("%.1f", duration) .. "s)", duration + 1)

        local tween = TweenService:Create(root, TweenInfo.new(duration, Enum.EasingStyle.Linear), {
            CFrame = targetCF
        })
        tween:Play()
    else
        Notify("Safe TP", "No incomplete generators found", 2)
    end
end)

activeCategoryName = "Settings"
MakeSection("THEME & APPEARANCE")

do
    local themeOrder = {"NovaPay", "Luminary", "Axis"}
    local themeDropBtn, themeListFrame, modeBtn

    local function colorEq(a, b)
        return math.abs(a.R - b.R) < 0.01 and math.abs(a.G - b.G) < 0.01 and math.abs(a.B - b.B) < 0.01
    end

    function applyVDTheme(themeName, modeName, saveToFile)
        if not VDThemePresets[themeName] then themeName = "NovaPay" end
        if modeName ~= "Dark" and modeName ~= "Light" then modeName = "Dark" end

        local oldTheme = {}
        for k, v in pairs(Theme) do oldTheme[k] = v end

        currentVDThemeName = themeName
        currentVDThemeMode = modeName
        local preset = VDThemePresets[themeName]
        local newPal = preset[modeName]
        for k, v in pairs(newPal) do Theme[k] = v end

        local remap = {}
        for k, oldCol in pairs(oldTheme) do
            if newPal[k] then
                table.insert(remap, {oldCol, newPal[k]})
            end
        end
        local function mapColor(c)
            for _, pair in ipairs(remap) do
                if colorEq(c, pair[1]) then return pair[2] end
            end
            return nil
        end

        local cornerPx = preset.Corner or 8
        for _, obj in ipairs(MainFrame:GetDescendants()) do
            if obj:IsA("UICorner") then
                if obj.CornerRadius.Scale == 0 then
                    obj.CornerRadius = UDim.new(0, cornerPx == 0 and 0 or math.min(obj.CornerRadius.Offset > 0 and obj.CornerRadius.Offset or cornerPx, 12))
                elseif cornerPx == 0 then
                    obj.CornerRadius = UDim.new(0, 0)
                end
            elseif obj:IsA("UIStroke") then
                local m = mapColor(obj.Color)
                if m then obj.Color = m end
            elseif obj:IsA("ScrollingFrame") then
                obj.ScrollBarImageColor3 = Theme.ScrollBar
            elseif obj:IsA("GuiObject") then
                local mBg = mapColor(obj.BackgroundColor3)
                if mBg then obj.BackgroundColor3 = mBg end
                if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
                    local mTxt = mapColor(obj.TextColor3)
                    if mTxt then obj.TextColor3 = mTxt end
                end
            end
        end

        MainFrame.BackgroundColor3 = Theme.Background
        mainStroke.Color = Theme.Border
        local mfCorner = MainFrame:FindFirstChildOfClass("UICorner")
        if mfCorner then mfCorner.CornerRadius = UDim.new(0, cornerPx == 0 and 0 or 12) end
        local gCorner = glass and glass:FindFirstChildOfClass("UICorner")
        if gCorner then gCorner.CornerRadius = UDim.new(0, cornerPx == 0 and 0 or 12) end
        if glass then glass.BackgroundColor3 = Theme.Accent end
        if RefreshBtn then RefreshBtn.TextColor3 = Color3.fromRGB(255, 255, 255) end
        if CloseBtn then CloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255) end
        if applyVDResizeTheme then applyVDResizeTheme(cornerPx) end

        if themeDropBtn then themeDropBtn.Text = "  Theme: " .. currentVDThemeName .. "  ▾" end
        if modeBtn then modeBtn.Text = "  Mode: " .. currentVDThemeMode end
        if currentCategory and setCategory then setCategory(currentCategory) end
        if refreshVDConfigList then refreshVDConfigList() end

        if saveToFile then
            pcall(function()
                if isfolder and makefolder and not isfolder("VIOLENCE_CONFIG") then
                    makefolder("VIOLENCE_CONFIG")
                end
                if writefile then
                    writefile(vdThemeFilePath, game:GetService("HttpService"):JSONEncode({
                        theme = currentVDThemeName,
                        mode = currentVDThemeMode
                    }))
                end
            end)
        end
    end

    themeDropBtn = Instance.new("TextButton", Content)
    themeDropBtn.Size = UDim2.new(1, 0, 0, 32)
    themeDropBtn.BackgroundColor3 = Theme.SurfaceAlt
    themeDropBtn.Text = "  Theme: " .. currentVDThemeName .. "  ▾"
    themeDropBtn.TextColor3 = Theme.Text
    themeDropBtn.Font = Enum.Font.GothamBold
    themeDropBtn.TextSize = 12
    themeDropBtn.TextXAlignment = Enum.TextXAlignment.Left
    themeDropBtn.LayoutOrder = nextOrder()
    Instance.new("UICorner", themeDropBtn).CornerRadius = UDim.new(0, 6)
    registerItem(themeDropBtn)

    themeListFrame = Instance.new("Frame", Content)
    themeListFrame.Size = UDim2.new(1, 0, 0, 0)
    themeListFrame.AutomaticSize = Enum.AutomaticSize.Y
    themeListFrame.BackgroundColor3 = Theme.Surface
    themeListFrame.BorderSizePixel = 0
    themeListFrame.Visible = false
    themeListFrame.LayoutOrder = nextOrder()
    Instance.new("UICorner", themeListFrame).CornerRadius = UDim.new(0, 6)
    local tlLayout = Instance.new("UIListLayout", themeListFrame)
    tlLayout.Padding = UDim.new(0, 3)
    local tlPad = Instance.new("UIPadding", themeListFrame)
    tlPad.PaddingTop = UDim.new(0, 4)
    tlPad.PaddingBottom = UDim.new(0, 4)
    tlPad.PaddingLeft = UDim.new(0, 6)
    tlPad.PaddingRight = UDim.new(0, 6)
    registerItem(themeListFrame)

    for _, tName in ipairs(themeOrder) do
        local opt = Instance.new("TextButton", themeListFrame)
        opt.Size = UDim2.new(1, 0, 0, 26)
        opt.BackgroundColor3 = Theme.SurfaceAlt
        opt.Text = "  " .. tName
        opt.TextColor3 = Theme.Text
        opt.Font = Enum.Font.GothamMedium
        opt.TextSize = 11
        opt.TextXAlignment = Enum.TextXAlignment.Left
        Instance.new("UICorner", opt).CornerRadius = UDim.new(0, 5)
        opt.MouseButton1Click:Connect(function()
            themeListFrame.Visible = false
            applyVDTheme(tName, currentVDThemeMode, true)
        end)
    end

    themeDropBtn.MouseButton1Click:Connect(function()
        themeListFrame.Visible = not themeListFrame.Visible
    end)

    modeBtn = Instance.new("TextButton", Content)
    modeBtn.Size = UDim2.new(1, 0, 0, 32)
    modeBtn.BackgroundColor3 = Theme.SurfaceAlt
    modeBtn.Text = "  Mode: " .. currentVDThemeMode
    modeBtn.TextColor3 = Theme.Text
    modeBtn.Font = Enum.Font.GothamBold
    modeBtn.TextSize = 12
    modeBtn.TextXAlignment = Enum.TextXAlignment.Left
    modeBtn.LayoutOrder = nextOrder()
    Instance.new("UICorner", modeBtn).CornerRadius = UDim.new(0, 6)
    registerItem(modeBtn)

    modeBtn.MouseButton1Click:Connect(function()
        local nextMode = (currentVDThemeMode == "Dark") and "Light" or "Dark"
        applyVDTheme(currentVDThemeName, nextMode, true)
    end)

    task.defer(function()
        applyVDTheme(currentVDThemeName, currentVDThemeMode, false)
    end)
end

MakeSection("CONFIG MANAGER (VIOLENCE)")

local configNameBox = MakeTextBox("Config Name", "default_config")

local function SaveViolenceConfig()
    local name = configNameBox.GetText()
    if not name or name == "" then Notify("Config", "Please enter a config name", 2) return end
    
    local configData = {
        __UITheme = currentVDThemeName,
        __UIMode = currentVDThemeMode,
    }
    for key, item in pairs(getgenv().ViolenceConfigRegistry) do
        if item.Obj and item.Obj.GetState then
            configData[key] = item.Obj.GetState()
        end
    end
    
    local HttpService = game:GetService("HttpService")
    local success, json = pcall(function() return HttpService:JSONEncode(configData) end)
    
    if success then
        pcall(function()
            if not isfolder("VIOLENCE_CONFIG") then makefolder("VIOLENCE_CONFIG") end
            writefile("VIOLENCE_CONFIG/" .. name .. ".json", json)
            Notify("Config", "Saved config: " .. name, 2)
            if refreshVDConfigList then refreshVDConfigList() end
        end)
    else
        Notify("Config", "Failed to encode config", 2)
    end
end

local function LoadViolenceConfig()
    local name = configNameBox.GetText()
    if not name or name == "" then Notify("Config", "Please enter a config name", 2) return end
    
    local HttpService = game:GetService("HttpService")
    pcall(function()
        if isfile("VIOLENCE_CONFIG/" .. name .. ".json") then
            local json = readfile("VIOLENCE_CONFIG/" .. name .. ".json")
            local configData = HttpService:JSONDecode(json)
            
            if configData.__UITheme and typeof(applyVDTheme) == "function" then
                applyVDTheme(configData.__UITheme, configData.__UIMode or currentVDThemeMode, true)
            end
            for key, val in pairs(configData) do
                if key ~= "__UITheme" and key ~= "__UIMode" then
                    local item = getgenv().ViolenceConfigRegistry[key]
                    if item and item.Obj and item.Obj.SetState then
                        item.Obj.SetState(val, false)
                    end
                end
            end
            Notify("Config", "Loaded config: " .. name, 2)
        else
            Notify("Config", "Config not found: " .. name, 2)
        end
    end)
end

local function DeleteViolenceConfig()
    local name = configNameBox.GetText()
    if not name or name == "" then Notify("Config", "Please enter a config name", 2) return end
    
    pcall(function()
        if isfile("VIOLENCE_CONFIG/" .. name .. ".json") then
            delfile("VIOLENCE_CONFIG/" .. name .. ".json")
            Notify("Config", "Deleted config: " .. name, 2)
            if refreshVDConfigList then refreshVDConfigList() end
        else
            Notify("Config", "Config not found: " .. name, 2)
        end
    end)
end

local function UnloadViolenceConfig()
    for key, item in pairs(getgenv().ViolenceConfigRegistry) do
        if item.Obj and item.Obj.SetState then
            if item.Type == "Toggle" then
                item.Obj.SetState(false, true)
            elseif item.Type == "Slider" then
                item.Obj.SetState(item.Default or 0, true)
            end
        end
    end
    Notify("Config", "Unloaded all Violence settings!", 2)
end

MakeButton("Save Config", SaveViolenceConfig)
MakeButton("Load Config", LoadViolenceConfig)
MakeButton("Delete Config", DeleteViolenceConfig)
MakeButton("Unload (Reset All)", UnloadViolenceConfig)

do
    local cfgListFrame = Instance.new("Frame", Content)
    cfgListFrame.Size = UDim2.new(1, 0, 0, 120)
    cfgListFrame.BackgroundColor3 = Theme.SurfaceAlt
    cfgListFrame.BackgroundTransparency = 0.3
    cfgListFrame.BorderSizePixel = 0
    cfgListFrame.LayoutOrder = nextOrder()
    Instance.new("UICorner", cfgListFrame).CornerRadius = UDim.new(0, 6)

    local cfgHeader = Instance.new("TextLabel", cfgListFrame)
    cfgHeader.Size = UDim2.new(1, -16, 0, 20)
    cfgHeader.Position = UDim2.new(0, 8, 0, 2)
    cfgHeader.BackgroundTransparency = 1
    cfgHeader.Text = "Saved Configs (0)"
    cfgHeader.TextColor3 = Theme.TextDim
    cfgHeader.Font = Enum.Font.GothamBold
    cfgHeader.TextSize = 11
    cfgHeader.TextXAlignment = Enum.TextXAlignment.Left

    local cfgScroll = Instance.new("ScrollingFrame", cfgListFrame)
    cfgScroll.Size = UDim2.new(1, -12, 1, -26)
    cfgScroll.Position = UDim2.new(0, 6, 0, 22)
    cfgScroll.BackgroundTransparency = 1
    cfgScroll.ScrollBarThickness = 4
    cfgScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    cfgScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    local cfgLayout = Instance.new("UIListLayout", cfgScroll)
    cfgLayout.Padding = UDim.new(0, 4)
    cfgLayout.SortOrder = Enum.SortOrder.LayoutOrder

    registerItem(cfgListFrame)

    function refreshVDConfigList()
        for _, ch in ipairs(cfgScroll:GetChildren()) do
            if ch:IsA("TextButton") then ch:Destroy() end
        end
        local names = {}
        pcall(function()
            if isfolder and makefolder and not isfolder("VIOLENCE_CONFIG") then makefolder("VIOLENCE_CONFIG") end
            if listfiles then
                for _, path in ipairs(listfiles("VIOLENCE_CONFIG")) do
                    local fname = tostring(path):match("([^/\\]+)%.json$")
                    if fname then table.insert(names, fname) end
                end
            end
        end)
        table.sort(names)
        cfgHeader.Text = "Saved Configs (" .. tostring(#names) .. ")"
        local selectedName = configNameBox.GetText()
        for _, cName in ipairs(names) do
            local b = Instance.new("TextButton", cfgScroll)
            b.Size = UDim2.new(1, -6, 0, 24)
            b.BackgroundColor3 = (cName == selectedName) and Theme.Accent or Color3.fromRGB(20, 20, 25)
            b.Text = "  " .. cName
            b.TextColor3 = Color3.fromRGB(255, 255, 255)
            b.Font = Enum.Font.GothamMedium
            b.TextSize = 11
            b.TextXAlignment = Enum.TextXAlignment.Left
            Instance.new("UICorner", b).CornerRadius = UDim.new(0, 4)
            b.MouseButton1Click:Connect(function()
                if configNameBox.SetText then configNameBox.SetText(cName) end
                refreshVDConfigList()
            end)
        end
    end
    refreshVDConfigList()
end

MakeSection("DEBUG")

MakeButton("Print All Remotes", function()
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    if not remotes then
        Notify("Debug", "No 'Remotes' folder found", 2)
        return
    end

    local count = 0
    local function scan(parent, indent)
        for _, child in ipairs(parent:GetChildren()) do
            local prefix = string.rep("  ", indent)
            local className = child.ClassName
            print(prefix .. child.Name .. " [" .. className .. "]")
            count = count + 1
            if #child:GetChildren() > 0 then
                scan(child, indent + 1)
            end
        end
    end

    print("========== VIOLENCE DISTRICT REMOTES ==========")
    scan(remotes, 0)
    print("===============================================")
    Notify("Debug", "Printed " .. count .. " remotes to console (F9)", 4)
end)



MakeSection("SCRIPT CONTROLS")

MakeLabel("Info: The 'R' button on the top right is to Refresh All ESPs when moving Maps.\nInfo: Tombol 'R' di kanan atas adalah untuk Refresh Semua ESP pada saat pindah Map.")

local function RefreshAllESP()
    stopPlayerESP()
    clearObjectESPByTag("All")
    if ESPConfig.PlayerESP then startPlayerESP() end
    if ESPConfig.GeneratorESP or ESPConfig.HookESP or ESPConfig.PalletESP or ESPConfig.TrapESP or ESPConfig.WindowESP or ESPConfig.GateESP or ESPConfig.ZombieESP then
        refreshObjectESP()
    end
end

RefreshBtn.MouseButton1Click:Connect(function()
    RefreshAllESP()
end)

task.spawn(function()
    while true do
        task.wait(60)
        pcall(function()
            RefreshAllESP()
        end)
    end
end)

LocalPlayer.CharacterAdded:Connect(function()
    lastAssetLoadReset = tick()
    pcall(function()
        local oldVM = workspace.CurrentCamera:FindFirstChild("VM")
        if oldVM and not oldVM:FindFirstChild("Head") and not oldVM:FindFirstChild("Torso") and not oldVM:FindFirstChildWhichIsA("BasePart") then 
            oldVM:Destroy() 
        end
        
        local anims = ReplicatedStorage:FindFirstChild("Animations")
        local oldMelee = anims and anims:FindFirstChild("Melee")
        if oldMelee and (oldMelee.AnimationId == "rbxassetid://0" or oldMelee.AnimationId == "") then 
            oldMelee:Destroy() 
        end
    end)

    task.delay(1.5, function()
        RefreshAllESP()
    end)
end)

MakeButton("Clear All ESP", function()
    stopPlayerESP()
    for _, child in ipairs(ESPFolder:GetChildren()) do child:Destroy() end
    ESPConfig.PlayerESP = false
    ESPConfig.GeneratorESP = false
    ESPConfig.HookESP = false
    ESPConfig.PalletESP = false
    ESPConfig.TrapESP = false
    ESPConfig.WindowESP = false
    ESPConfig.GateESP = false
    for _, obj in ipairs(GuiParent:FindFirstChild("PXViolenceDistrict") and GuiParent.PXViolenceDistrict:GetDescendants() or {}) do
        if obj:IsA("TextLabel") and (
            obj.Text == "Player ESP" or obj.Text == "Generator ESP" or 
            obj.Text == "Hook ESP" or obj.Text == "Pallet ESP" or 
            obj.Text == "Window ESP" or obj.Text == "Gate & Lever ESP") then
            local toggleFrame = obj.Parent
            local indicator = toggleFrame:FindFirstChild("Indicator")
            if indicator then
                obj.TextColor3 = Theme.TextDim
                indicator.BackgroundColor3 = Theme.ToggleOff
                indicator.UIStroke.Color = Theme.Border
                TweenService:Create(indicator.Knob, TweenInfo.new(0.2), {
                    Position = UDim2.new(0, 2, 0.5, 0),
                    BackgroundColor3 = Theme.TextDim
                }):Play()
            end
        end
    end

    Notify("ESP", "All ESP cleared & disabled", 2)
end)

MakeButton("Unload Script", function()
    triggerUnload()
end)

triggerUnload = function()
    if getgenv().VDUnloading then return end
    getgenv().VDUnloading = true
    getgenv().VDUnloaded = true

    Notify("Script", "Unloading & resetting features...", 1)

    -- 1. Matikan semua toggle aktif via ViolenceConfigRegistry agar callback disable ikut jalan
    if type(getgenv().ViolenceConfigRegistry) == "table" then
        for _, entry in pairs(getgenv().ViolenceConfigRegistry) do
            if type(entry) == "table" and entry.Type == "Toggle" and entry.Obj then
                local ok, isOn = pcall(entry.Obj.GetState)
                if ok and isOn then
                    pcall(entry.Obj.SetState, false, false)
                end
            end
        end
    end

    -- 2. Reset eksplisit state visual/camera/lighting/ESP/trail
    pcall(function() if toggleFullbright then toggleFullbright(false) end end)
    pcall(function() if toggleMaxZoom then toggleMaxZoom(false) end end)
    pcall(function() if removeSelendang then removeSelendang() end end)
    pcall(function() if vdAntiLagActive then resetVDAntiLag() end end)

    if godModeConnection then
        pcall(function() godModeConnection:Disconnect() end)
        godModeConnection = nil
    end
    if getgenv().VDSpeedBoostConnection then
        pcall(function() getgenv().VDSpeedBoostConnection:Disconnect() end)
        getgenv().VDSpeedBoostConnection = nil
    end
    if getgenv().SkillCheckLoggerConnection then
        pcall(function() getgenv().SkillCheckLoggerConnection:Disconnect() end)
        getgenv().SkillCheckLoggerConnection = nil
    end
    if _G.VDNoAimShiftLoop then
        pcall(function() _G.VDNoAimShiftLoop:Disconnect() end)
        _G.VDNoAimShiftLoop = nil
    end
    if uiShortcutConn then
        pcall(function() uiShortcutConn:Disconnect() end)
        uiShortcutConn = nil
    end
    if cursorRenderConn then
        pcall(function() cursorRenderConn:Disconnect() end)
        cursorRenderConn = nil
    end

    -- 3. Kembalikan Remote (Healing & Fall) ke kondisi asli
    pcall(function()
        local remotes = ReplicatedStorage:FindFirstChild("Remotes")
        if remotes then
            local heal = remotes:FindFirstChild("Healing")
            if heal and originalHealRemotes then
                for name, original in pairs(originalHealRemotes) do
                    local dummy = heal:FindFirstChild(name)
                    if dummy then dummy:Destroy() end
                    original.Parent = heal
                end
                table.clear(originalHealRemotes)
            end
            local mechanics = remotes:FindFirstChild("Mechanics")
            if mechanics and originalFallRemote and not mechanics:FindFirstChild("Fall") then
                local orig = originalFallRemote:Clone()
                orig.Parent = mechanics
            end
        end
    end)

    -- 4. Kembalikan properti karakter ke default
    pcall(function()
        local c = LocalPlayer.Character
        local h = c and c:FindFirstChildOfClass("Humanoid")
        if h then
            h.MaxHealth = 100
            h.Health = math.min(h.Health, 100)
            h.CameraOffset = Vector3.new(0, 0, 0)
        end
    end)

    -- 5. Reset seluruh flag fitur/loop global
    autoAttackActive = false
    _G.VDBrutalAttack = false
    _G.VDOneHitAttack = false
    killAllActive = false
    kebalTwistActive = false
    isShootingTwist = false
    autoParryActive = false
    parryNoCooldownActive = false
    advancedRemoteSpyActive = false
    _G.VDInfFlashlight = false
    _G.VDAutoCarryFailsafe = false
    _G.VDAutoGenerator = false
    _G.VDAutoHeal = false
    _G.VDVaccineActive = false
    _G.VDCureLagFixActive = false
    _G.PartESPGarbageCollector = false
    getgenv().SpeedBoostActive = false
    getgenv().VaultLandingActive = false
    getgenv().PerfectLandingActive = false
    getgenv().AntiFallActive = false
    getgenv().VDAutoSelfGen = false
    getgenv().VDAutoFarmGen = false

    -- 6. Bersihkan ESP & overlay UI
    pcall(function()
        for k in pairs(ESPConfig) do
            if type(ESPConfig[k]) == "boolean" then ESPConfig[k] = false end
        end
    end)
    pcall(function() stopPlayerESP() end)
    pcall(function() clearObjectESPByTag("All") end)
    for _, conn in ipairs(objectESPConns) do pcall(function() conn:Disconnect() end) end
    table.clear(objectESPConns)

    task.wait(0.15)

    if crosshairDot then pcall(function() crosshairDot:Destroy() end); crosshairDot = nil end
    if fpsLabel and fpsLabel.Parent then pcall(function() fpsLabel.Parent:Destroy() end) end

    pcall(function() if CursorGui then CursorGui:Destroy() end end)
    UserInputService.MouseIconEnabled = true

    pcall(function() if ESPFolder then ESPFolder:Destroy() end end)
    pcall(function() if ScreenGui then ScreenGui:Destroy() end end)
    getgenv().VDUnloading = false
end

activeCategoryName = "Contributors"
MakeSection("CONTRIBUTORS")

do
    local contributors = {
        { role = "👑 FOUNDER", name = "Pixecute" },
        { role = "💻 DEVELOPER", name = "Luck" },
        { role = "🧪 COMMIT & TESTER", name = "Ibrut" },
    }
    for _, c in ipairs(contributors) do
        local card = Instance.new("Frame", Content)
        card.Size = UDim2.new(1, 0, 0, 48)
        card.BackgroundColor3 = Theme.SurfaceAlt
        card.BackgroundTransparency = 0.2
        card.BorderSizePixel = 0
        card.LayoutOrder = nextOrder()
        Instance.new("UICorner", card).CornerRadius = UDim.new(0, 6)

        local stroke = Instance.new("UIStroke", card)
        stroke.Color = Theme.Border
        stroke.Thickness = 1
        stroke.Transparency = 0.55
        stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

        local accentLine = Instance.new("Frame", card)
        accentLine.Size = UDim2.new(0, 46, 0, 2)
        accentLine.Position = UDim2.new(0.5, 0, 1, -4)
        accentLine.AnchorPoint = Vector2.new(0.5, 1)
        accentLine.BackgroundColor3 = Theme.Accent
        accentLine.BackgroundTransparency = 0.2
        accentLine.BorderSizePixel = 0
        Instance.new("UICorner", accentLine).CornerRadius = UDim.new(1, 0)

        local roleLbl = Instance.new("TextLabel", card)
        roleLbl.Size = UDim2.new(1, -16, 0, 16)
        roleLbl.Position = UDim2.new(0.5, 0, 0, 7)
        roleLbl.AnchorPoint = Vector2.new(0.5, 0)
        roleLbl.BackgroundTransparency = 1
        roleLbl.Text = c.role
        roleLbl.TextColor3 = Theme.Accent
        roleLbl.TextStrokeColor3 = Theme.Accent
        roleLbl.TextStrokeTransparency = 0.78
        roleLbl.Font = Enum.Font.GothamBold
        roleLbl.TextSize = 11
        roleLbl.TextXAlignment = Enum.TextXAlignment.Center

        local nameLbl = Instance.new("TextLabel", card)
        nameLbl.Size = UDim2.new(1, -16, 0, 18)
        nameLbl.Position = UDim2.new(0.5, 0, 0, 23)
        nameLbl.AnchorPoint = Vector2.new(0.5, 0)
        nameLbl.BackgroundTransparency = 1
        nameLbl.Text = c.name
        nameLbl.TextColor3 = Theme.Text
        nameLbl.Font = Enum.Font.GothamBold
        nameLbl.TextSize = 14
        nameLbl.TextXAlignment = Enum.TextXAlignment.Center

        registerItem(card)
    end
end

setCategory("ESP")

Notify("PIXECUTE", "Violence District loaded!", 3)

    _G.VDCureLagFixActive = true
    task.spawn(function()
        while _G.VDCureLagFixActive do
            task.wait(5)
            pcall(function()
                local rs = game:GetService("ReplicatedStorage")
                local cure = rs:FindFirstChild("Killers") and rs.Killers:FindFirstChild("Cure")
                if cure and cure:FindFirstChild("Skins") then
                    for _, skin in ipairs(cure.Skins:GetChildren()) do
                        local weapon = skin:FindFirstChild("Weapon")
                        if weapon and weapon:FindFirstChild("Flask") then
                            weapon.Flask:Destroy()
                        end
                    end
                end
            end)
        end
    end)
    
    _G.VDVaccineActive = true
    task.spawn(function()
        while _G.VDVaccineActive do
            task.wait(3)
            pcall(function()
                local lp = game:GetService("Players").LocalPlayer
                if not lp then return end
                
                local ps = lp:FindFirstChild("PlayerScripts")
                if ps then
                    
                    local broken = {} 
                    for _, name in ipairs(broken) do
                        local s = ps:FindFirstChild(name)
                        if s then
                            s.Disabled = true
                            s:Destroy()
                            LogVDError("Vaccine", "Destroyed broken script: " .. name)
                        end
                    end
                end
                
                if lp.Character then
                    local instinct = lp.Character:FindFirstChild("Instinct")
                    if instinct and instinct:IsA("LocalScript") then
                        instinct.Disabled = true
                        instinct:Destroy()
                        LogVDError("Vaccine", "Destroyed broken Instinct script")
                    end
                end
                
                local pg = lp:FindFirstChild("PlayerGui")
                if pg then
                    local spec = pg:FindFirstChild("Spectator")
                    if spec then
                        for _, desc in ipairs(spec:GetDescendants()) do
                            if desc:IsA("LocalScript") and desc.Name == "LocalScript" and desc.Parent and desc.Parent.Name == "TextBox" then
                                desc.Disabled = true
                                desc:Destroy()
                                LogVDError("Vaccine", "Destroyed broken Spectator TextBox script")
                            end
                        end
                    end
                end
            end)
        end
    end)
getgenv().SpeedBoostMultiplier = getgenv().SpeedBoostMultiplier or 0.03

local ActualPlayerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")

getgenv().TempSpeedBoostMultiplier = 0
local tempBoosts = {}
getgenv().ApplyTempSpeedBoost = function(multiplier, duration)
    local boost = { mult = multiplier, expires = tick() + duration }
    table.insert(tempBoosts, boost)
    
    if type(addSelendang) == "function" and LocalPlayer and LocalPlayer.Character and speedTrailOn then
        addSelendang(LocalPlayer.Character)
    end
    
    local function updateTempMultiplier()
        local maxMult = 0
        local now = tick()
        for i = #tempBoosts, 1, -1 do
            local b = tempBoosts[i]
            if now >= b.expires then
                table.remove(tempBoosts, i)
            else
                if b.mult > maxMult then
                    maxMult = b.mult
                end
            end
        end
        getgenv().TempSpeedBoostMultiplier = maxMult
        
        if maxMult <= 0 and not getgenv().SpeedBoostActive and type(removeSelendang) == "function" then
            removeSelendang()
        end
    end
    
    updateTempMultiplier()
    
    task.spawn(function()
        task.wait(duration)
        updateTempMultiplier()
    end)
end

if getgenv().VDSpeedBoostConnection then
    getgenv().VDSpeedBoostConnection:Disconnect()
    getgenv().VDSpeedBoostConnection = nil
end

getgenv().VDSpeedBoostConnection = RunService.Heartbeat:Connect(function(dt)
    local tempMult = getgenv().TempSpeedBoostMultiplier or 0
    local speedBoostActive = getgenv().SpeedBoostActive
    if not speedBoostActive and tempMult <= 0 then return end
    
    local char = LocalPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not root or not hum then return end
    
    if char:GetAttribute("Knocked") or char:GetAttribute("IsDead") or
       char:GetAttribute("Stunned") or char:GetAttribute("IsStunned") then
        return
    end
    if hum.Health <= 0 then return end
    if hum:GetState() == Enum.HumanoidStateType.Dead then return end
    if hum:GetState() == Enum.HumanoidStateType.Seated then return end
    if hum.MoveDirection.Magnitude < 0.1 then return end
    
    local UserInputService = game:GetService("UserInputService")
    local isSprinting = false
    pcall(function()
        isSprinting = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
            or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
    end)
    if hum.WalkSpeed > 15 then isSprinting = true end
    
    if isSprinting or tempMult > 0 then
        local userVal = 0
        if speedBoostActive then
            userVal = tonumber(getgenv().SpeedBoostMultiplier) or 0.03
        end
        if tempMult > userVal then
            userVal = tempMult
        end
        local safeMultiplier = math.clamp(userVal, 0, 1.0)
        local frameStep = math.min(safeMultiplier * math.clamp((dt or 0.016) * 20, 0.25, 1.0), 0.032)
        if frameStep > 0.001 then
            local moveDir = hum.MoveDirection
            local rayParams = RaycastParams.new()
            rayParams.FilterType = Enum.RaycastFilterType.Exclude
            rayParams.FilterDescendantsInstances = {char}
            local wallHit = Workspace:Raycast(root.Position, moveDir * (frameStep + 1.5), rayParams)
            if not wallHit then
                pcall(function()
                    char:TranslateBy(moveDir * frameStep)
                end)
            end
        end
    end
end)


local function isTryingToMove()
    for _, key in ipairs(UserInputService:GetKeysPressed()) do
        if key.KeyCode == Enum.KeyCode.W or key.KeyCode == Enum.KeyCode.A or key.KeyCode == Enum.KeyCode.S or key.KeyCode == Enum.KeyCode.D then
            return true
        end
    end
    local gamepad = UserInputService:GetGamepadState(Enum.UserInputType.Gamepad1)
    for _, input in ipairs(gamepad) do
        if input.KeyCode == Enum.KeyCode.Thumbstick1 and input.Position.Magnitude > 0.2 then
            return true
        end
    end
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum and hum.MoveDirection.Magnitude > 0.05 then
        return true
    end
    return false
end


local function disableSkillcheckScript(parent)
    if not parent or not getgenv().AntiFailGenActive then return end
    for _, child in ipairs(parent:GetChildren()) do
        if child:IsA("LocalScript") and (child.Name == "Skillcheck-gen" or child.Name:find("Skillcheck")) then
            child.Enabled = false
        end
    end
end

RunService.Stepped:Connect(function()
    if isTryingToMove() and getgenv().AntiFailGenActive then
        disableSkillcheckScript(LocalPlayer.Character)
        disableSkillcheckScript(ActualPlayerGui)
        
        local char = LocalPlayer.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        
        
        if root and root.Anchored then
            root.Anchored = false
        end
        if hum and hum.WalkSpeed < 10 then
            hum.WalkSpeed = 16
        end
    end
end)

local HeartbeatConnection = nil
local VisibilityConnection = nil

getgenv().InitializeAutoPerfect = function()
    task.spawn(function()
        local prompt = ActualPlayerGui:WaitForChild("SkillCheckPromptGui", 10)
        local check = prompt and prompt:WaitForChild("Check", 10)
        if not check then return end
        
        local line = check:WaitForChild("Line")
        local goal = check:WaitForChild("Goal")
        
        if VisibilityConnection then VisibilityConnection:Disconnect() end
        if getgenv().SkillCheckLoggerConnection then getgenv().SkillCheckLoggerConnection:Disconnect() end
        
        VisibilityConnection = check:GetPropertyChangedSignal("Visible"):Connect(function()
            if check.Visible then
                local UserInputService = game:GetService("UserInputService")
                if getgenv().SkillCheckLoggerConnection then getgenv().SkillCheckLoggerConnection:Disconnect() end
                
                getgenv().SkillCheckLoggerConnection = UserInputService.InputBegan:Connect(function(input, gameProcessed)
                    if input.KeyCode == Enum.KeyCode.Space then
                        local tp = check:FindFirstChild("TrapPerfect")
                        local tg = check:FindFirstChild("TrapGoal")
                        local isTrap = (tp and tp.Visible) or (tg and tg.Visible)
                        local activeGoal = (isTrap and ((tp and tp.Visible and tp) or tg)) or goal
                        local lr = line.Rotation % 360
                        local gr = activeGoal.Rotation % 360
                        local diff = (lr - gr) % 360
                        warn(string.format("[SKILL CHECK LOGGER] %s | Line: %.1f | ActiveGoal: %.1f | Diff: %.1f | Goal(V=%s,R=%.1f) | TrapGoal(V=%s,R=%.1f) | TrapPerfect(V=%s,R=%.1f)",
                            isTrap and "TRAP" or "GEN", lr, gr, diff,
                            tostring(goal.Visible), goal.Rotation % 360,
                            tostring(tg and tg.Visible), tg and (tg.Rotation % 360) or -1,
                            tostring(tp and tp.Visible), tp and (tp.Rotation % 360) or -1))
                        
                        
                        local childNames = ""
                        for _, v in ipairs(check:GetChildren()) do
                            childNames = childNames .. v.Name .. ", "
                        end
                        print("[SKILL CHECK LOGGER] UI Elements in Check: " .. childNames)
                    end
                end)

                if isTryingToMove() and getgenv().AntiFailGenActive then
                    disableSkillcheckScript(LocalPlayer.Character)
                    disableSkillcheckScript(ActualPlayerGui)
                    return
                end
                
                if not getgenv().AutoPerfectActive then return end
                if HeartbeatConnection then HeartbeatConnection:Disconnect() end
                if not getgenv()._AutoPerfectUnstickConn then
                    getgenv()._AutoPerfectUnstickConn = UserInputService.InputBegan:Connect(function(input, gp)
                        if gp or not getgenv().AutoPerfectActive then return end
                        if input.KeyCode == Enum.KeyCode.W or input.KeyCode == Enum.KeyCode.A or input.KeyCode == Enum.KeyCode.S or input.KeyCode == Enum.KeyCode.D then
                            pcall(function()
                                if check and check.Visible then return end
                                local char = LocalPlayer.Character
                                local ci = char and char:FindFirstChild("CheckInterractable")
                                if ci and ci:GetAttribute("isRepairing") then
                                    ci:SetAttribute("isRepairing", false)
                                    local hrp = char:FindFirstChild("HumanoidRootPart")
                                    if hrp then
                                        pcall(function() game:GetService("CollectionService"):RemoveTag(hrp, "doing action") end)
                                    end
                                    local hum = char:FindFirstChildOfClass("Humanoid")
                                    if hum then
                                        hum.AutoRotate = true
                                        if hum.WalkSpeed < 16 then hum.WalkSpeed = 16 end
                                    end
                                    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
                                    local mech = remotes and remotes:FindFirstChild("Mechanics")
                                    local cancel = mech and mech:FindFirstChild("cancelaction")
                                    if cancel then cancel:FireServer() end
                                end
                            end)
                        end
                    end)
                end
                
                local hasPressedForThisCycle = false
                local lastDiff = nil
                local lastActiveGoal = nil
                local lastPressTime = 0
                local tp = check:FindFirstChild("TrapPerfect")
                local tg = check:FindFirstChild("TrapGoal")
                HeartbeatConnection = RunService.Heartbeat:Connect(function()
                    if not getgenv().AutoPerfectActive or not check.Visible then
                        if HeartbeatConnection then HeartbeatConnection:Disconnect() HeartbeatConnection = nil end
                        return
                    end
                    
                    local isTrap = (tp and tp.Visible) or (tg and tg.Visible)
                    local activeGoal = (isTrap and ((tp and tp.Visible and tp) or tg)) or goal
                    if activeGoal ~= lastActiveGoal then
                        lastActiveGoal = activeGoal
                        lastDiff = nil
                    end
                    local lr, gr = line.Rotation % 360, activeGoal.Rotation % 360
                    local currentDiff = (lr - gr) % 360
                    
                    if currentDiff < 85 or currentDiff > 155 then
                        hasPressedForThisCycle = false
                    end
                    
                    if not hasPressedForThisCycle and (os.clock() - (getgenv()._AutoPerfectLastPress or 0)) >= 0.25 then
                        local shouldPress = false
                        local targetCenter = 108
                        if lastDiff then
                            local delta = ((currentDiff - lastDiff + 180) % 360) - 180
                            if math.abs(delta) < 40 then
                                if delta >= 0 then
                                    if currentDiff >= 105.5 and currentDiff <= 110.5 then
                                        shouldPress = true
                                    else
                                        local sweep = (currentDiff - lastDiff) % 360
                                        local targetOffset = (targetCenter - lastDiff) % 360
                                        if sweep < 40 and targetOffset <= sweep then
                                            shouldPress = true
                                        end
                                    end
                                else
                                    local ccwPred = (currentDiff + delta) % 360
                                    if ccwPred >= 106 and ccwPred <= 111.5 then
                                        shouldPress = true
                                    else
                                        local revSweep = (lastDiff - ccwPred) % 360
                                        local revTargetOffset = (lastDiff - targetCenter) % 360
                                        if revSweep < 40 and revTargetOffset <= revSweep then
                                            shouldPress = true
                                        end
                                    end
                                end
                            end
                        elseif currentDiff >= 106 and currentDiff <= 110.5 then
                            shouldPress = true
                        end
                        
                        if shouldPress then
                            hasPressedForThisCycle = true
                            lastPressTime = os.clock()
                            getgenv()._AutoPerfectLastPress = lastPressTime
                            local VirtualInputManager = game:GetService("VirtualInputManager")
                            VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.Space, false, game)
                            task.delay(0.03, function()
                                VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.Space, false, game)
                            end)
                            
                            pcall(function()
                                local function getMobileCheckBtn()
                                    local pgui = ActualPlayerGui
                                    local controls = pgui:FindFirstChild("Controls") or (pgui:FindFirstChild("Survivor-mob") and pgui["Survivor-mob"]:FindFirstChild("Controls"))
                                    if controls and controls:FindFirstChild("action") then
                                        local check = controls.action:FindFirstChild("check")
                                        if check and check.Visible then
                                            return controls.action
                                        end
                                    end
                                    local actionFolder = pgui:FindFirstChild("action")
                                    if actionFolder then 
                                        local check = actionFolder:FindFirstChild("check")
                                        if check and check.Visible then
                                            return actionFolder
                                        end
                                    end
                                    return nil
                                end
                                
                                local checkBtn = getMobileCheckBtn()
                                if checkBtn then
                                    if firesignal then
                                        pcall(function() firesignal(checkBtn.InputBegan, {UserInputType = Enum.UserInputType.Touch, UserInputState = Enum.UserInputState.Begin}) end)
                                        pcall(function() firesignal(checkBtn.InputBegan, {UserInputType = Enum.UserInputType.MouseButton1, UserInputState = Enum.UserInputState.Begin}) end)
                                        pcall(function() firesignal(checkBtn.MouseButton1Down) end)
                                        pcall(function() firesignal(checkBtn.MouseButton1Click) end)
                                        pcall(function() firesignal(checkBtn.Activated) end)
                                    elseif getconnections then
                                        for _, conn in ipairs(getconnections(checkBtn.InputBegan)) do
                                            pcall(function() conn:Function({UserInputType = Enum.UserInputType.Touch, UserInputState = Enum.UserInputState.Begin}) end)
                                        end
                                        for _, conn in ipairs(getconnections(checkBtn.MouseButton1Down)) do pcall(function() conn:Function() end) end
                                        for _, conn in ipairs(getconnections(checkBtn.MouseButton1Click)) do pcall(function() conn:Function() end) end
                                    end
                                    
                                    local absPos = checkBtn.AbsolutePosition
                                    local absSize = checkBtn.AbsoluteSize
                                    if absPos and absSize and absSize.X > 0 and absSize.Y > 0 then
                                        local sg = checkBtn:FindFirstAncestorWhichIsA("ScreenGui")
                                        local inset = game:GetService("GuiService"):GetGuiInset()
                                        local cx = absPos.X + (absSize.X / 2)
                                        local cy = absPos.Y + (absSize.Y / 2)
                                        if not sg or not sg.IgnoreGuiInset then
                                            cx = cx + inset.X
                                            cy = cy + inset.Y
                                        end
                                        VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, true, game, 1)
                                        task.delay(0.05, function() 
                                            pcall(function() VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, false, game, 1) end)
                                        end)
                                    end
                                end
                            end)

                            task.spawn(function()
                                task.wait(0.01)
                                VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.Space, false, game)
                            end)
                        end
                    end
                    
                    lastDiff = currentDiff
                end)
            else
                if HeartbeatConnection then 
                    HeartbeatConnection:Disconnect() 
                    HeartbeatConnection = nil 
                end
                if getgenv().SkillCheckLoggerConnection then
                    getgenv().SkillCheckLoggerConnection:Disconnect()
                    getgenv().SkillCheckLoggerConnection = nil
                end
            end
        end)
    end)
end

local function SetupStateBoosts(char)
    local hum = char:WaitForChild("Humanoid", 10)
    if not hum then return end

    local spawnTime = tick()
    local lastVaultTime = 0
    local lastGroundedY = 0
    local fallStart = 0
    local fallStartY = 0
    local isValidFall = false
    
    local function getDistanceToGround()
        local root = char:FindFirstChild("HumanoidRootPart")
        if not root then return 0 end
        local raycastParams = RaycastParams.new()
        raycastParams.FilterDescendantsInstances = {char}
        raycastParams.FilterType = Enum.RaycastFilterType.Exclude
        
        local raycastResult = workspace:Raycast(root.Position, Vector3.new(0, -30, 0), raycastParams)
        if raycastResult then
            return raycastResult.Distance
        end
        return 30
    end

    local stateConnection
    stateConnection = hum.StateChanged:Connect(function(oldState, newState)
        if not char or not char.Parent or not hum or not hum.Parent then
            stateConnection:Disconnect()
            return
        end
        
        -- Capture the ground Y position before leaving the ground
        if newState == Enum.HumanoidStateType.Freefall or newState == Enum.HumanoidStateType.Jumping then
            if oldState == Enum.HumanoidStateType.Running or oldState == Enum.HumanoidStateType.RunningNoPhysics or oldState == Enum.HumanoidStateType.Landed then
                local root = char:FindFirstChild("HumanoidRootPart")
                if root then
                    lastGroundedY = root.Position.Y
                end
            end
        end

        if newState == Enum.HumanoidStateType.Freefall then
            fallStart = tick()
            local root = char:FindFirstChild("HumanoidRootPart")
            fallStartY = root and root.Position.Y or 0
            
            -- Check if character is actually high in the air (prevents crouching/hit triggers)
            local dist = getDistanceToGround()
            isValidFall = dist > 5.5
        elseif newState == Enum.HumanoidStateType.Landed then
            local fallDuration = tick() - fallStart
            local timeSinceLastVault = tick() - lastVaultTime
            local timeSinceSpawn = tick() - spawnTime
            
            local root = char:FindFirstChild("HumanoidRootPart")
            local fallDistance = 0
            local netDrop = 0
            if root then
                if fallStartY > 0 then
                    fallDistance = fallStartY - root.Position.Y
                end
                if lastGroundedY > 0 then
                    netDrop = lastGroundedY - root.Position.Y
                end
            end
            
            -- Must be a valid air fall, duration > 0.15s, vertical fall distance > 4, net drop > 2.5 studs
            if isValidFall and fallDuration > 0.15 and fallDistance > 4 and netDrop > 2.5 and getgenv().PerfectLandingActive and timeSinceLastVault > 2.2 and timeSinceSpawn > 4 then
                if type(getgenv().ApplyTempSpeedBoost) == "function" then
                    getgenv().ApplyTempSpeedBoost(getgenv().PerfectLandingSpeed or 0.3, getgenv().PerfectLandingDuration or 3)
                end
            end
            isValidFall = false
        end
    end)

    local function hookCheckInterractable(ci)
        local connections = {}
        for _, attr in ipairs({"isVaulting", "isSliding", "isDroppingPallet"}) do
            local attrConnection = ci:GetAttributeChangedSignal(attr):Connect(function()
                if not char or not char.Parent or not ci or not ci.Parent then
                    for _, c in ipairs(connections) do c:Disconnect() end
                    return
                end
                if ci:GetAttribute(attr) == true and getgenv().VaultLandingActive then
                    lastVaultTime = tick()
                    if type(getgenv().ApplyTempSpeedBoost) == "function" then
                        getgenv().ApplyTempSpeedBoost(getgenv().VaultLandingSpeed or 0.1, getgenv().VaultLandingDuration or 2)
                    end
                end
            end)
            table.insert(connections, attrConnection)
        end
    end

    local existingCI = char:FindFirstChild("CheckInterractable")
    if existingCI then
        hookCheckInterractable(existingCI)
    end
    char.ChildAdded:Connect(function(child)
        if child.Name == "CheckInterractable" then
            hookCheckInterractable(child)
        end
    end)

    local proxConnection
    proxConnection = game:GetService("RunService").Heartbeat:Connect(function()
        if not char or not char.Parent or not hum or not hum.Parent then
            proxConnection:Disconnect()
            return
        end
        if getgenv().VaultLandingActive then
            local root = char:FindFirstChild("HumanoidRootPart")
            if root and hum.MoveDirection.Magnitude > 0 then
                local isOffGround = (hum.FloorMaterial == Enum.Material.Air) or (hum:GetState() == Enum.HumanoidStateType.Freefall) or (hum:GetState() == Enum.HumanoidStateType.Jumping)
                if isOffGround then
                    if not getgenv().GlobalVaultCache then
                        getgenv().GlobalVaultCache = {}
                        for _, obj in ipairs(workspace:GetDescendants()) do
                            if obj:IsA("BasePart") and (string.find(obj.Name, "VaultTrigger") or string.find(obj.Name, "PalletPointSlide")) then
                                table.insert(getgenv().GlobalVaultCache, obj)
                            end
                        end
                    end
                    
                    if tick() - lastVaultTime > 2 then
                        for _, vault in ipairs(getgenv().GlobalVaultCache) do
                            if vault.Parent and (root.Position - vault.Position).Magnitude < 5 then
                                lastVaultTime = tick()
                                if type(getgenv().ApplyTempSpeedBoost) == "function" then
                                    getgenv().ApplyTempSpeedBoost(getgenv().VaultLandingSpeed or 0.1, getgenv().VaultLandingDuration or 2)
                                end
                                break
                            end
                        end
                    end
                end
            end
        end
    end)
end

LocalPlayer.CharacterAdded:Connect(function(char)
    if HeartbeatConnection then HeartbeatConnection:Disconnect() end
    if VisibilityConnection then VisibilityConnection:Disconnect() end
    
    char.ChildAdded:Connect(function(child)
        if getgenv().AntiFailGenActive and isTryingToMove() and child:IsA("LocalScript") and (child.Name == "Skillcheck-gen" or child.Name:find("Skillcheck")) then
            child.Enabled = false
        end
    end)
    
    task.spawn(SetupStateBoosts, char)
    
    task.wait(1)
    if getgenv().InitializeAutoPerfect then
        getgenv().InitializeAutoPerfect()
    end
end)

if LocalPlayer.Character then
    task.spawn(SetupStateBoosts, LocalPlayer.Character)
end

ActualPlayerGui.ChildAdded:Connect(function(child)
    if child.Name == "SkillCheckPromptGui" then
        if getgenv().InitializeAutoPerfect then
            getgenv().InitializeAutoPerfect()
        end
    elseif getgenv().AntiFailGenActive and isTryingToMove() and child:IsA("LocalScript") and (child.Name == "Skillcheck-gen" or child.Name:find("Skillcheck")) then
        child.Enabled = false
    end
end)

if getgenv().InitializeAutoPerfect then
    getgenv().InitializeAutoPerfect()
end


local universeId = game.GameId
local placeId = game.PlaceId
if placeId == 6739698191 or universeId == 93978595733734 or placeId == 93978595733734 then
    if not getgenv().KingsScourgeHooked then
        getgenv().KingsScourgeHooked = true
        local oldNamecall
        local namecallFunc = function(self, ...)
            local method = getnamecallmethod()
            if not checkcaller() and method == "FireServer" and typeof(self) == "Instance" then
                if self.Name == "KingScourgeHit" then
                    local args = {n = select("#", ...), ...}
                    if getgenv().AutoPerfectActive or getgenv().AntiFailGenActive then
                        if args[2] == "fail" then
                            args[2] = "success"
                        end
                    end
                    return oldNamecall(self, unpack(args, 1, args.n))
                elseif (self.Name == "VaultEvent" or self.Name == "VaultCompleteEvent") and getgenv().VDFastVaultActive then
                    local args = {n = select("#", ...), ...}
                    if self.Name == "VaultEvent" then
                        args[2] = true
                        args[5] = "fast"
                        if args.n < 5 then args.n = 5 end
                    elseif self.Name == "VaultCompleteEvent" then
                        args[2] = true
                        if args.n < 2 then args.n = 2 end
                    end
                    task.spawn(function()
                        pcall(function()
                            local remotes = ReplicatedStorage:FindFirstChild("Remotes")
                            local win = remotes and remotes:FindFirstChild("Window")
                            local fastEv = win and win:FindFirstChild("fastvault")
                            if fastEv then fastEv:FireServer(LocalPlayer) end
                        end)
                    end)
                    return oldNamecall(self, unpack(args, 1, args.n))
                end
            end
            return oldNamecall(self, ...)   
        end
        if type(hookmetamethod) == "function" then
            local safeClosure = type(newcclosure) == "function" and newcclosure(namecallFunc) or namecallFunc
            oldNamecall = hookmetamethod(game, "__namecall", safeClosure)
            print("[CIT] hookmetamethod didukung! Fitur Bypass Pengaman Auto Perfect aktif.")
        else
            warn("[CIT] Executor Anda tidak mendukung 'hookmetamethod'.")
            warn("[CIT] Beberapa fitur berikut TIDAK AKAN BERFUNGSI:")
            warn("[CIT] - Bypass Pengaman Auto Perfect (KingScourgeHit)")
            if type(Notify) == "function" then
                Notify("Peringatan", "Executor tidak support hookmetamethod! Beberapa fitur Violence tidak akan berfungsi.", 6)
            end
        end
    end
else
    print("[CIT] BypassAnticheat Diaktifkan")
end
end
task.spawn(func)
