local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local LocalPlayer = Players.LocalPlayer

----------------------------------------------------
-- CRITICAL FOLDER CHECK & KICK LOGIC
----------------------------------------------------
local currentRooms = Workspace:FindFirstChild("CurrentRooms")
if not currentRooms then
	LocalPlayer:Kick('Folder "CurrentRooms" Is Missing')
	return
end

local CUSTOM_NAME = "LuaRoomExporter"
local Copied_Rooms = 0
local LOGGER_SCRIPT_NAME = "CopiedRoomsLogger"

local isRunning = false
local isProcessing = false
local isPlacing = false
local isMinimized = false
local keepPropsEnabled = false -- Toggle state for keeping props inside rooms
local currentVersion = "v1"
local targetParentService = ServerStorage -- Default storage target

local TARGET_CONTAINERS = {
	"Rooms",
	"Siderooms",
	"RiftRooms",
}

local FOLDER_MAP = {
	["A"] = "Archives",
	["B"] = "Backdoors",
	["H"] = "Hotel",
	["G"] = "Greenhouse",
	["M"] = "Mines",
	["W"] = "Sewer",
	["O"] = "Garden",
	["R"] = "Rooms",
	["S"] = "Stairwell",
	["E"] = "Estate",
	["V"] = "Vault",
	["RIFT"] = "RiftRooms",
}

local allowedCategories = {
	["A"] = true,
	["B"] = true,
	["H"] = true,
	["G"] = true,
	["M"] = true,
	["W"] = true,
	["O"] = true,
	["R"] = true,
	["S"] = true,
	["E"] = true,
	["V"] = true,
	["RIFT"] = true,
}

----------------------------------------------------
-- GAME LOGGER SCRIPT HELPER
----------------------------------------------------
local function updateGameLogger()
	local loggerScript = game:FindFirstChild(LOGGER_SCRIPT_NAME)
	if not loggerScript or not loggerScript:IsA("Script") then
		loggerScript = Instance.new("Script")
		loggerScript.Name = LOGGER_SCRIPT_NAME
	end
	loggerScript.Disabled = true
	loggerScript.Source = string.format('print("%s Copied %d")', CUSTOM_NAME, Copied_Rooms)
	loggerScript.Parent = game
end

updateGameLogger()

----------------------------------------------------
-- UI CREATION
----------------------------------------------------
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "LuaRoomExporterGui"
screenGui.ResetOnSpawn = false
screenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")

local frame = Instance.new("Frame")
frame.Name = "MainFrame"
frame.Size = UDim2.new(0, 240, 0, 700)
frame.Position = UDim2.new(0, 20, 0.5, -350)
frame.BackgroundColor3 = Color3.fromRGB(35, 35, 40)
frame.BorderSizePixel = 0
frame.Parent = screenGui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = frame

-- Top Bar for Dragging and Title
local topBar = Instance.new("Frame")
topBar.Name = "TopBar"
topBar.Size = UDim2.new(1, 0, 0, 35)
topBar.BackgroundTransparency = 1
topBar.Parent = frame

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -40, 1, 0)
title.Position = UDim2.new(0, 10, 0, 0)
title.BackgroundTransparency = 1
title.Text = "Lua Room & Prop Exporter"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.TextSize = 15
title.Font = Enum.Font.SourceSansBold
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = topBar

-- Minimize Button
local minimizeBtn = Instance.new("TextButton")
minimizeBtn.Name = "MinimizeBtn"
minimizeBtn.Size = UDim2.new(0, 30, 0, 30)
minimizeBtn.Position = UDim2.new(1, -35, 0, 2)
minimizeBtn.BackgroundColor3 = Color3.fromRGB(60, 60, 65)
minimizeBtn.Text = "-"
minimizeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
minimizeBtn.Font = Enum.Font.SourceSansBold
minimizeBtn.TextSize = 18
minimizeBtn.Parent = topBar

local minCorner = Instance.new("UICorner")
minCorner.CornerRadius = UDim.new(0, 4)
minCorner.Parent = minimizeBtn

-- Container for interactive options
local contentContainer = Instance.new("ScrollingFrame")
contentContainer.Name = "ContentContainer"
contentContainer.Size = UDim2.new(1, 0, 1, -35)
contentContainer.Position = UDim2.new(0, 0, 0, 35)
contentContainer.BackgroundTransparency = 1
contentContainer.BorderSizePixel = 0
contentContainer.CanvasSize = UDim2.new(0, 0, 0, 680)
contentContainer.ScrollBarThickness = 4
contentContainer.Parent = frame

local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 5)
listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Parent = contentContainer

-- Version Input Box Container
local versionBoxContainer = Instance.new("Frame")
versionBoxContainer.Size = UDim2.new(0.9, 0, 0, 32)
versionBoxContainer.BackgroundTransparency = 1
versionBoxContainer.LayoutOrder = 1
versionBoxContainer.Parent = contentContainer

local versionLabel = Instance.new("TextLabel")
versionLabel.Size = UDim2.new(0.4, 0, 1, 0)
versionLabel.BackgroundTransparency = 1
versionLabel.Text = "Version:"
versionLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
versionLabel.TextSize = 14
versionLabel.Font = Enum.Font.SourceSansSemibold
versionLabel.TextXAlignment = Enum.TextXAlignment.Left
versionLabel.Parent = versionBoxContainer

local versionInput = Instance.new("TextBox")
versionInput.Size = UDim2.new(0.6, 0, 1, 0)
versionInput.Position = UDim2.new(0.4, 0, 0, 0)
versionInput.BackgroundColor3 = Color3.fromRGB(50, 50, 55)
versionInput.Text = "v1"
versionInput.TextColor3 = Color3.fromRGB(255, 255, 255)
versionInput.TextSize = 14
versionInput.Font = Enum.Font.SourceSans
versionInput.Parent = versionBoxContainer

local inputCorner = Instance.new("UICorner")
inputCorner.CornerRadius = UDim.new(0, 5)
inputCorner.Parent = versionInput

versionInput.FocusLost:Connect(function()
	if versionInput.Text ~= "" then
		currentVersion = versionInput.Text
	else
		versionInput.Text = currentVersion
	end
end)

-- Target Parent Service Selector Button
local targetBtn = Instance.new("TextButton")
targetBtn.Name = "TargetBtn"
targetBtn.Size = UDim2.new(0.9, 0, 0, 32)
targetBtn.BackgroundColor3 = Color3.fromRGB(80, 80, 140)
targetBtn.Text = "Target: ServerStorage"
targetBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
targetBtn.Font = Enum.Font.SourceSansBold
targetBtn.TextSize = 13
targetBtn.LayoutOrder = 2
targetBtn.Parent = contentContainer

local targetCorner = Instance.new("UICorner")
targetCorner.CornerRadius = UDim.new(0, 5)
targetCorner.Parent = targetBtn

targetBtn.MouseButton1Click:Connect(function()
	if targetParentService == ServerStorage then
		targetParentService = ReplicatedStorage
		targetBtn.Text = "Target: ReplicatedStorage"
		targetBtn.BackgroundColor3 = Color3.fromRGB(80, 140, 80)
	elseif targetParentService == ReplicatedStorage then
		targetParentService = Workspace
		targetBtn.Text = "Target: Workspace"
		targetBtn.BackgroundColor3 = Color3.fromRGB(140, 80, 80)
	else
		targetParentService = ServerStorage
		targetBtn.Text = "Target: ServerStorage"
		targetBtn.BackgroundColor3 = Color3.fromRGB(80, 80, 140)
	end
end)

-- Keep Props Toggle Button
local keepPropsBtn = Instance.new("TextButton")
keepPropsBtn.Name = "KeepPropsBtn"
keepPropsBtn.Size = UDim2.new(0.9, 0, 0, 32)
keepPropsBtn.BackgroundColor3 = Color3.fromRGB(178, 34, 34)
keepPropsBtn.Text = "Keep Props: OFF"
keepPropsBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
keepPropsBtn.Font = Enum.Font.SourceSansBold
keepPropsBtn.TextSize = 13
keepPropsBtn.LayoutOrder = 3
keepPropsBtn.Parent = contentContainer

local keepPropsCorner = Instance.new("UICorner")
keepPropsCorner.CornerRadius = UDim.new(0, 5)
keepPropsCorner.Parent = keepPropsBtn

keepPropsBtn.MouseButton1Click:Connect(function()
	keepPropsEnabled = not keepPropsEnabled
	if keepPropsEnabled then
		keepPropsBtn.BackgroundColor3 = Color3.fromRGB(46, 139, 87)
		keepPropsBtn.Text = "Keep Props: ON"
	else
		keepPropsBtn.BackgroundColor3 = Color3.fromRGB(178, 34, 34)
		keepPropsBtn.Text = "Keep Props: OFF"
	end
end)

-- Main Start / Stop Button
local startBtn = Instance.new("TextButton")
startBtn.Name = "StartBtn"
startBtn.Size = UDim2.new(0.9, 0, 0, 35)
startBtn.BackgroundColor3 = Color3.fromRGB(220, 50, 50)
startBtn.Text = "START COPYING"
startBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
startBtn.Font = Enum.Font.SourceSansBold
startBtn.TextSize = 15
startBtn.LayoutOrder = 4
startBtn.Parent = contentContainer

local startCorner = Instance.new("UICorner")
startCorner.CornerRadius = UDim.new(0, 6)
startCorner.Parent = startBtn

-- Auto Prop Placement Button (Uses Active Target Service)
local autoPlaceBtn = Instance.new("TextButton")
autoPlaceBtn.Name = "AutoPlaceBtn"
autoPlaceBtn.Size = UDim2.new(0.9, 0, 0, 32)
autoPlaceBtn.BackgroundColor3 = Color3.fromRGB(55, 115, 145)
autoPlaceBtn.Text = "AUTO PLACE PROPS"
autoPlaceBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
autoPlaceBtn.Font = Enum.Font.SourceSansBold
autoPlaceBtn.TextSize = 13
autoPlaceBtn.LayoutOrder = 5
autoPlaceBtn.Parent = contentContainer

local autoPlaceCorner = Instance.new("UICorner")
autoPlaceCorner.CornerRadius = UDim.new(0, 5)
autoPlaceCorner.Parent = autoPlaceBtn

-- Category Buttons List
local categories = {
	{Key = "A", Name = "Archives"},
	{Key = "B", Name = "Backdoors"},
	{Key = "H", Name = "Hotel"},
	{Key = "G", Name = "Greenhouse"},
	{Key = "M", Name = "Mines"},
	{Key = "W", Name = "Sewer"},
	{Key = "O", Name = "Garden"},
	{Key = "R", Name = "Rooms"},
	{Key = "S", Name = "Stairwell"},
	{Key = "E", Name = "Estate"},
	{Key = "V", Name = "Vault"},
	{Key = "RIFT", Name = "RiftRooms"},
}

for order, cat in ipairs(categories) do
	local btn = Instance.new("TextButton")
	btn.Name = cat.Name .. "Btn"
	btn.Size = UDim2.new(0.9, 0, 0, 28)
	btn.BackgroundColor3 = Color3.fromRGB(46, 139, 87)
	btn.Text = cat.Name .. " (" .. cat.Key .. "): ON"
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.Font = Enum.Font.SourceSansSemibold
	btn.TextSize = 13
	btn.LayoutOrder = order + 5
	btn.Parent = contentContainer

	btn.MouseButton1Click:Connect(function()
		allowedCategories[cat.Key] = not allowedCategories[cat.Key]
		if allowedCategories[cat.Key] then
			btn.BackgroundColor3 = Color3.fromRGB(46, 139, 87)
			btn.Text = cat.Name .. " (" .. cat.Key .. "): ON"
		else
			btn.BackgroundColor3 = Color3.fromRGB(178, 34, 34)
			btn.Text = cat.Name .. " (" .. cat.Key .. "): OFF"
		end
	end)
end

----------------------------------------------------
-- DRAGGABLE LOGIC
----------------------------------------------------
local dragging, dragStart, startPos

topBar.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		dragStart = input.Position
		startPos = frame.Position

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
		frame.Position = UDim2.new(
			startPos.X.Scale,
			startPos.X.Offset + delta.X,
			startPos.Y.Scale,
			startPos.Y.Offset + delta.Y
		)
	end
end)

----------------------------------------------------
-- MINIMIZE LOGIC
----------------------------------------------------
minimizeBtn.MouseButton1Click:Connect(function()
	isMinimized = not isMinimized
	if isMinimized then
		contentContainer.Visible = false
		frame.Size = UDim2.new(0, 240, 0, 35)
		minimizeBtn.Text = "+"
	else
		contentContainer.Visible = true
		frame.Size = UDim2.new(0, 240, 0, 700)
		minimizeBtn.Text = "-"
	end
end)

----------------------------------------------------
-- ROOM CLONING LOGIC
----------------------------------------------------
local function getDestinationFolders(categoryName, versionName)
	local mainFolder = targetParentService:FindFirstChild(categoryName)
	if not mainFolder then
		mainFolder = Instance.new("Folder")
		mainFolder.Name = categoryName
		mainFolder.Parent = targetParentService
	end

	local versionFolder = mainFolder:FindFirstChild(versionName)
	if not versionFolder then
		versionFolder = Instance.new("Folder")
		versionFolder.Name = versionName
		versionFolder.Parent = mainFolder
	end

	local roomsFolder = versionFolder:FindFirstChild("Rooms")
	if not roomsFolder then
		roomsFolder = Instance.new("Folder")
		roomsFolder.Name = "Rooms"
		roomsFolder.Parent = versionFolder
	end

	local propsFolder
	if not keepPropsEnabled then
		propsFolder = versionFolder:FindFirstChild("Props")
		if not propsFolder then
			propsFolder = Instance.new("Folder")
			propsFolder.Name = "Props"
			propsFolder.Parent = versionFolder
		end
	end

	local sideroomsFolder = versionFolder:FindFirstChild("Siderooms")
	if not sideroomsFolder then
		sideroomsFolder = Instance.new("Folder")
		sideroomsFolder.Name = "Siderooms"
		sideroomsFolder.Parent = versionFolder
	end

	local riftRoomsFolder = versionFolder:FindFirstChild("RiftRooms")
	if not riftRoomsFolder then
		riftRoomsFolder = Instance.new("Folder")
		riftRoomsFolder.Name = "RiftRooms"
		riftRoomsFolder.Parent = versionFolder
	end

	return roomsFolder, propsFolder, sideroomsFolder, riftRoomsFolder
end

local function copyPropertiesDeep(original, clone)
	for _, origChild in ipairs(original:GetDescendants()) do
		local relativePath = origChild:GetFullName():sub(#original:GetFullName() + 2)
		if relativePath ~= "" then
			local cloneChild = clone:FindFirstChild(relativePath, true)
			if cloneChild then
				for attrName, attrVal in pairs(origChild:GetAttributes()) do
					cloneChild:SetAttribute(attrName, attrVal)
				end
			end
		end
	end
end

local function renameNumericBaseParts(targetModel)
	for _, desc in ipairs(targetModel:GetDescendants()) do
		if desc:IsA("BasePart") and string.match(desc.Name, "^%d+$") then
			desc.Name = "Base"
		end
	end
end

local function isRoomLoaded(room)
	local timeout = 10
	local startTime = os.clock()

	while #room:GetChildren() == 0 and (os.clock() - startTime) < timeout do
		task.wait(0.2)
	end

	local lastCount = #room:GetDescendants()
	local stableChecks = 0

	while (os.clock() - startTime) < timeout do
		task.wait(0.3)
		local currentCount = #room:GetDescendants()
		if currentCount == lastCount then
			stableChecks += 1
			if stableChecks >= 3 then
				return true
			end
		else
			lastCount = currentCount
			stableChecks = 0
		end
	end

	return #room:GetChildren() > 0
end

local function getTargetCFrame(item)
	if item:IsA("Model") then
		local success, cf = pcall(function()
			return item:GetPivot()
		end)
		if success and cf then
			return cf
		end
	elseif item:IsA("BasePart") then
		return item.CFrame
	end
	local firstPart = item:FindFirstChildWhichIsA("BasePart", true)
	if firstPart then
		return firstPart.CFrame
	end
	return CFrame.new()
end

local function processRoom(room)
	if not isRunning then return end

	local rawName = room:GetAttribute("RawName")
	if not rawName or typeof(rawName) ~= "string" or #rawName == 0 then
		rawName = room:GetAttribute("OriginalName")
	end

	if not rawName or typeof(rawName) ~= "string" or #rawName == 0 then return end

	local targetFolderName
	local categoryKey

	if string.find(rawName, "RiftRoom") then
		targetFolderName = FOLDER_MAP["RIFT"]
		categoryKey = "RIFT"
	else
		local firstLetter = string.sub(rawName, 1, 1):upper()
		targetFolderName = FOLDER_MAP[firstLetter]
		categoryKey = firstLetter
	end

	if not targetFolderName or not allowedCategories[categoryKey] then return end

	local roomsFolder, propsFolder, sideroomsFolder, riftRoomsFolder = getDestinationFolders(targetFolderName, currentVersion)

	-- Strict anti-duplication check
	if roomsFolder:FindFirstChild(rawName) then
		return
	end

	if not isRoomLoaded(room) then return end

	if roomsFolder:FindFirstChild(rawName) then
		return
	end

	local function populateProps(pFolder, assetsFolder, roomInstance)
		local function handleProp(propChild)
			if not propChild:IsA("Model") and not propChild:IsA("BasePart") then return end

			local originalCFrame = getTargetCFrame(propChild)

			if not pFolder:FindFirstChild(propChild.Name) then
				propChild:Clone().Parent = pFolder
			end

			local placementPart = Instance.new("Part")
			placementPart.Name = "PropPlacement"
			placementPart.Size = Vector3.new(2, 2, 2)
			placementPart.Anchored = true
			placementPart.CanCollide = false
			placementPart.Transparency = 0.5
			placementPart.BrickColor = BrickColor.new("Bright orange")
			placementPart.CFrame = originalCFrame

			local propNameVal = Instance.new("StringValue")
			propNameVal.Name = "PropName"
			propNameVal.Value = propChild.Name
			propNameVal.Parent = placementPart

			local surfGui = Instance.new("SurfaceGui")
			surfGui.Face = Enum.NormalId.Front
			surfGui.Parent = placementPart

			local textLabel = Instance.new("TextLabel")
			textLabel.Size = UDim2.new(1, 0, 1, 0)
			textLabel.BackgroundTransparency = 1
			textLabel.Text = "Prop: " .. propChild.Name
			textLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
			textLabel.TextScaled = true
			textLabel.Font = Enum.Font.SourceSansBold
			textLabel.Parent = surfGui

			placementPart.Parent = roomInstance
		end

		for _, propChild in ipairs(assetsFolder:GetChildren()) do
			if propChild:IsA("Folder") then
				for _, subChild in ipairs(propChild:GetChildren()) do
					handleProp(subChild)
				end
			else
				handleProp(propChild)
			end
		end
	end

	local newInstance = Instance.new("Model")
	newInstance.Name = rawName

	for _, child in ipairs(room:GetChildren()) do
		if keepPropsEnabled then
			child:Clone().Parent = newInstance
		else
			if child.Name ~= "Assets" then
				child:Clone().Parent = newInstance
			end
		end
	end

	local assetsFolder = room:FindFirstChild("Assets")
	if assetsFolder and not keepPropsEnabled then
		populateProps(propsFolder, assetsFolder, newInstance)
	end

	for _, child in ipairs(room:GetDescendants()) do
		if (child:IsA("Model") or child:IsA("BasePart")) and string.match(child.Name, "Sideroom") then
			if string.find(child.Name, "RiftRoom") then
				if not riftRoomsFolder:FindFirstChild(child.Name) then
					local sideClone = child:Clone()
					sideClone.Parent = riftRoomsFolder
				end
			else
				if not sideroomsFolder:FindFirstChild(child.Name) then
					local sideClone = child:Clone()
					sideClone.Parent = sideroomsFolder
				end
			end
		end
	end

	local roomWeight = room:GetAttribute("Weight")
	if roomWeight and (typeof(roomWeight) == "number" or tonumber(roomWeight)) then
		local weightVal = Instance.new("NumberValue")
		weightVal.Name = "Weight"
		weightVal.Value = tonumber(roomWeight)
		weightVal.Parent = newInstance
	end

	copyPropertiesDeep(room, newInstance)
	renameNumericBaseParts(newInstance)

	local currentPivot = room:IsA("Model") and room:GetPivot() or (room:IsA("BasePart") and room.CFrame or CFrame.new())
	local snappedY = math.floor(currentPivot.Position.Y / 50 + 0.5) * 50
	newInstance:PivotTo(CFrame.new(0, snappedY, 0) * (currentPivot - currentPivot.Position))

	newInstance.Parent = roomsFolder

	Copied_Rooms += 1
	updateGameLogger()
end

local function checkAndCopyRooms()
	if isProcessing or not isRunning then return end
	isProcessing = true
	for _, room in ipairs(currentRooms:GetChildren()) do
		if not isRunning then break end
		processRoom(room)
	end
	isProcessing = false
end

----------------------------------------------------
-- AUTO PROP PLACEMENT LOGIC (USES ACTIVE TARGET)
----------------------------------------------------
local function applyPivot(instance, targetCFrame)
	if instance:IsA("Model") then
		instance:PivotTo(targetCFrame)
	elseif instance:IsA("BasePart") then
		instance.CFrame = targetCFrame
	else
		local primaryPart = instance:FindFirstChildWhichIsA("BasePart", true)
		if primaryPart then
			primaryPart.CFrame = targetCFrame
		end
	end
end

local function placePropsInContainer(containerFolder, propsFolder)
	if not containerFolder then return 0 end

	local placedCount = 0

	for _, roomOrItem in ipairs(containerFolder:GetChildren()) do
		if roomOrItem:IsA("Model") or roomOrItem:IsA("Folder") then
			for _, child in ipairs(roomOrItem:GetDescendants()) do
				if child.Name == "PropPlacement" then
					local propNameVal = child:FindFirstChild("PropName")
					if propNameVal and propNameVal:IsA("StringValue") then
						local propTemplate = propsFolder:FindFirstChild(propNameVal.Value)
						if propTemplate then
							local markerPivot = getTargetCFrame(child)
							local spawnedProp = propTemplate:Clone()
							spawnedProp.Parent = roomOrItem
							applyPivot(spawnedProp, markerPivot)
							child:Destroy()
							placedCount += 1
						end
					end
				end
			end
		end
	end

	return placedCount
end

local function autoPlacePropsOnActiveTarget()
	if isPlacing then return end
	isPlacing = true
	autoPlaceBtn.Text = "PLACING..."
	autoPlaceBtn.BackgroundColor3 = Color3.fromRGB(160, 120, 40)

	local totalPlaced = 0
	local ok, err = pcall(function()
		for _, catFolder in ipairs(targetParentService:GetChildren()) do
			if catFolder:IsA("Folder") then
				for _, verFolder in ipairs(catFolder:GetChildren()) do
					if verFolder:IsA("Folder") then
						local propsFolder = verFolder:FindFirstChild("Props")
						if propsFolder then
							for _, containerName in ipairs(TARGET_CONTAINERS) do
								local containerFolder = verFolder:FindFirstChild(containerName)
								totalPlaced += placePropsInContainer(containerFolder, propsFolder)
							end
						end
					end
				end
			end
		end
	end)

	isPlacing = false

	if not ok then
		warn("Auto Prop Placement failed on " .. targetParentService.Name .. ": " .. tostring(err))
		autoPlaceBtn.Text = "ERROR (CHECK OUTPUT)"
		autoPlaceBtn.BackgroundColor3 = Color3.fromRGB(178, 34, 34)
	else
		print(string.format("Auto Prop Placement complete on %s (%d placed).", targetParentService.Name, totalPlaced))
		autoPlaceBtn.Text = string.format("PLACED: %d PROPS", totalPlaced)
		autoPlaceBtn.BackgroundColor3 = Color3.fromRGB(46, 139, 87)
	end

	task.delay(2, function()
		if autoPlaceBtn and autoPlaceBtn.Parent then
			autoPlaceBtn.Text = "AUTO PLACE PROPS"
			autoPlaceBtn.BackgroundColor3 = Color3.fromRGB(55, 115, 145)
		end
	end)
end

----------------------------------------------------
-- BUTTON & EVENT CONNECTIONS
----------------------------------------------------
startBtn.MouseButton1Click:Connect(function()
	isRunning = not isRunning
	if isRunning then
		startBtn.BackgroundColor3 = Color3.fromRGB(46, 139, 87)
		startBtn.Text = "STOP COPYING"
		task.spawn(checkAndCopyRooms)
	else
		startBtn.BackgroundColor3 = Color3.fromRGB(220, 50, 50)
		startBtn.Text = "START COPYING"
	end
end)

autoPlaceBtn.MouseButton1Click:Connect(function()
	task.spawn(autoPlacePropsOnActiveTarget)
end)

currentRooms.ChildAdded:Connect(function(child)
	if isRunning then
		processRoom(child)
	end
end)