local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")
local player = Players.LocalPlayer

local PlayerAnimationPlayer = {
    CurrentAnimationId = nil,
    AnimationTrack = nil,
    PlayerClone = nil,
    CloneAnimationTrack = nil,
    IsFrozen = false,
    OriginalWalkSpeed = 16,
    OriginalJumpPower = 50
}

-- Freeze player movement
function PlayerAnimationPlayer:FreezePlayer()
    if not player.Character then return end
    
    local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
    if humanoid then
        self.OriginalWalkSpeed = humanoid.WalkSpeed
        self.OriginalJumpPower = humanoid.JumpPower
        
        humanoid.WalkSpeed = 0
        humanoid.JumpPower = 0
        self.IsFrozen = true
    end
end

-- Unfreeze player movement
function PlayerAnimationPlayer:UnfreezePlayer()
    if not player.Character then return end
    
    local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
    if humanoid then
        humanoid.WalkSpeed = self.OriginalWalkSpeed
        humanoid.JumpPower = self.OriginalJumpPower
        self.IsFrozen = false
    end
end

-- Create player clone for cutscene
function PlayerAnimationPlayer:CreatePlayerClone()
    if self.PlayerClone then
        self.PlayerClone:Destroy()
        self.PlayerClone = nil
    end
    
    if not player.Character then return nil end
    
    -- Create clone model
    local clone = player.Character:Clone()
    clone.Name = "PlayerAnimationClone"
    
    -- Remove scripts and controllers from clone
    for _, child in pairs(clone:GetDescendants()) do
        if child:IsA("Script") or child:IsA("LocalScript") then
            child:Destroy()
        end
    end
    
    -- Position clone exactly at player position
    clone:SetPrimaryPartCFrame(player.Character:GetPrimaryPartCFrame())
    clone.Parent = workspace
    
    -- Freeze clone in place
    local humanoid = clone:FindFirstChildOfClass("Humanoid")
    if humanoid then
        humanoid.WalkSpeed = 0
        humanoid.JumpPower = 0
    end
    
    -- Make all parts non-collidable and anchored
    for _, part in pairs(clone:GetDescendants()) do
        if part:IsA("BasePart") then
            part.CanCollide = false
            part.Anchored = true
        end
    end
    
    -- Add label to identify clone
    local billboard = Instance.new("BillboardGui")
    billboard.Size = UDim2.new(0, 200, 0, 50)
    billboard.StudsOffset = Vector3.new(0, 3, 0)
    billboard.Adornee = clone:FindFirstChild("Head") or clone.PrimaryPart
    billboard.Parent = clone
    
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, 0, 1, 0)
    label.BackgroundTransparency = 1
    label.Text = "Animation Clone"
    label.TextColor3 = Color3.new(1, 1, 1)
    label.TextScaled = true
    label.Parent = billboard
    
    self.PlayerClone = clone
    return clone
end

-- Stop all current animations
function PlayerAnimationPlayer:StopAllAnimations()
    if player.Character then
        local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
        if humanoid then
            local animator = humanoid:FindFirstChildOfClass("Animator")
            if animator then
                for _, track in pairs(animator:GetPlayingAnimationTracks()) do
                    track:Stop()
                end
            end
        end
    end
end

-- Play animation on target character
function PlayerAnimationPlayer:PlayAnimationOnCharacter(character, animationId)
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not humanoid then return nil end
    
    local animation = Instance.new("Animation")
    animation.AnimationId = "http://www.roblox.com/asset/?id=" .. animationId
    
    local success, track = pcall(function()
        local animator = humanoid:FindFirstChildOfClass("Animator")
        if not animator then
            animator = Instance.new("Animator")
            animator.Parent = humanoid
        end
        return animator:LoadAnimation(animation)
    end)
    
    if success and track then
        track:Play()
        return track
    end
    
    return nil
end

-- Main function to play animation
function PlayerAnimationPlayer:PlayAnimation(animationId, useCutscene)
    if not player.Character then
        return false, "Character not found"
    end
    
    local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
    if not humanoid then
        return false, "Humanoid not found"
    end
    
    -- Stop previous animations
    self:StopAllAnimations()
    if self.AnimationTrack then
        self.AnimationTrack:Stop()
        self.AnimationTrack = nil
    end
    if self.CloneAnimationTrack then
        self.CloneAnimationTrack:Stop()
        self.CloneAnimationTrack = nil
    end
    
    -- Freeze player
    self:FreezePlayer()
    
    -- Play animation on player
    self.AnimationTrack = self:PlayAnimationOnCharacter(player.Character, animationId)
    if not self.AnimationTrack then
        self:UnfreezePlayer()
        return false, "Failed to load animation on player"
    end
    
    -- Handle cutscene mode
    if useCutscene then
        local clone = self:CreatePlayerClone()
        if clone then
            self.CloneAnimationTrack = self:PlayAnimationOnCharacter(clone, animationId)
            if not self.CloneAnimationTrack then
                self:CleanupClone()
                return false, "Failed to load animation on clone"
            end
        else
            return false, "Failed to create player clone"
        end
    end
    
    -- Set up stop connection
    self.AnimationTrack.Stopped:Connect(function()
        self:StopAnimation()
    end)
    
    return true, "Animation playing"
end

-- Stop animation and cleanup
function PlayerAnimationPlayer:StopAnimation()
    if self.AnimationTrack then
        self.AnimationTrack:Stop()
        self.AnimationTrack = nil
    end
    
    if self.CloneAnimationTrack then
        self.CloneAnimationTrack:Stop()
        self.CloneAnimationTrack = nil
    end
    
    self:UnfreezePlayer()
    self:CleanupClone()
end

-- Cleanup clone
function PlayerAnimationPlayer:CleanupClone()
    if self.PlayerClone then
        self.PlayerClone:Destroy()
        self.PlayerClone = nil
    end
end

-- Create GUI
function PlayerAnimationPlayer:CreateGUI()
    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "PlayerAnimationPlayerGUI"
    screenGui.Parent = CoreGui
    
    local mainFrame = Instance.new("Frame")
    mainFrame.Size = UDim2.new(0, 350, 0, 300)
    mainFrame.Position = UDim2.new(0.1, 0, 0.1, 0)
    mainFrame.BackgroundColor3 = Color3.fromRGB(45, 45, 55)
    mainFrame.BorderSizePixel = 2
    mainFrame.BorderColor3 = Color3.fromRGB(80, 80, 100)
    mainFrame.Parent = screenGui
    
    local titleBar = Instance.new("Frame")
    titleBar.Size = UDim2.new(1, 0, 0, 30)
    titleBar.Position = UDim2.new(0, 0, 0, 0)
    titleBar.BackgroundColor3 = Color3.fromRGB(60, 60, 80)
    titleBar.BorderSizePixel = 0
    titleBar.Parent = mainFrame
    
    local titleLabel = Instance.new("TextLabel")
    titleLabel.Size = UDim2.new(1, -60, 1, 0)
    titleLabel.Position = UDim2.new(0, 10, 0, 0)
    titleLabel.BackgroundTransparency = 1
    titleLabel.Text = "Animation Player"
    titleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    titleLabel.TextSize = 16
    titleLabel.TextXAlignment = Enum.TextXAlignment.Left
    titleLabel.Parent = titleBar
    
    local closeButton = Instance.new("TextButton")
    closeButton.Size = UDim2.new(0, 30, 0, 30)
    closeButton.Position = UDim2.new(1, -30, 0, 0)
    closeButton.BackgroundColor3 = Color3.fromRGB(200, 60, 60)
    closeButton.Text = "X"
    closeButton.TextColor3 = Color3.fromRGB(255, 255, 255)
    closeButton.Parent = titleBar
    
    local inputLabel = Instance.new("TextLabel")
    inputLabel.Size = UDim2.new(0, 150, 0, 30)
    inputLabel.Position = UDim2.new(0, 20, 0, 40)
    inputLabel.BackgroundTransparency = 1
    inputLabel.Text = "Animation ID:"
    inputLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    inputLabel.TextXAlignment = Enum.TextXAlignment.Left
    inputLabel.Parent = mainFrame
    
    local animationInput = Instance.new("TextBox")
    animationInput.Size = UDim2.new(0, 200, 0, 35)
    animationInput.Position = UDim2.new(0, 140, 0, 40)
    animationInput.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
    animationInput.TextColor3 = Color3.fromRGB(255, 255, 255)
    animationInput.PlaceholderText = "Enter Animation ID..."
    animationInput.Text = ""
    animationInput.Parent = mainFrame
    
    local cutsceneFrame = Instance.new("Frame")
    cutsceneFrame.Size = UDim2.new(0, 310, 0, 50)
    cutsceneFrame.Position = UDim2.new(0, 20, 0, 90)
    cutsceneFrame.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
    cutsceneFrame.BorderSizePixel = 0
    cutsceneFrame.Parent = mainFrame
    
    local cutsceneLabel = Instance.new("TextLabel")
    cutsceneLabel.Size = UDim2.new(0, 100, 1, 0)
    cutsceneLabel.Position = UDim2.new(0, 10, 0, 0)
    cutsceneLabel.BackgroundTransparency = 1
    cutsceneLabel.Text = "Cutscene Mode:"
    cutsceneLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    cutsceneLabel.TextXAlignment = Enum.TextXAlignment.Left
    cutsceneLabel.Parent = cutsceneFrame
    
    local cutsceneCheckbox = Instance.new("TextButton")
    cutsceneCheckbox.Size = UDim2.new(0, 30, 0, 30)
    cutsceneCheckbox.Position = UDim2.new(0, 120, 0, 10)
    cutsceneCheckbox.BackgroundColor3 = Color3.fromRGB(80, 80, 100)
    cutsceneCheckbox.Text = ""
    cutsceneCheckbox.TextColor3 = Color3.fromRGB(255, 255, 255)
    cutsceneCheckbox.Parent = cutsceneFrame
    
    local cutsceneCheckmark = Instance.new("TextLabel")
    cutsceneCheckmark.Size = UDim2.new(1, 0, 1, 0)
    cutsceneCheckmark.Position = UDim2.new(0, 0, 0, 0)
    cutsceneCheckmark.BackgroundTransparency = 1
    cutsceneCheckmark.Text = "✓"
    cutsceneCheckmark.TextColor3 = Color3.fromRGB(0, 255, 0)
    cutsceneCheckmark.TextScaled = true
    cutsceneCheckmark.Visible = false
    cutsceneCheckmark.Parent = cutsceneCheckbox
    
    local cutsceneText = Instance.new("TextLabel")
    cutsceneText.Size = UDim2.new(0, 150, 1, 0)
    cutsceneText.Position = UDim2.new(0, 160, 0, 0)
    cutsceneText.BackgroundTransparency = 1
    cutsceneText.Text = "Player + Clone"
    cutsceneText.TextColor3 = Color3.fromRGB(200, 200, 255)
    cutsceneText.TextXAlignment = Enum.TextXAlignment.Left
    cutsceneText.Parent = cutsceneFrame
    
    local playButton = Instance.new("TextButton")
    playButton.Size = UDim2.new(0, 150, 0, 40)
    playButton.Position = UDim2.new(0.5, -75, 0, 150)
    playButton.Text = "Play Animation"
    playButton.BackgroundColor3 = Color3.fromRGB(80, 160, 80)
    playButton.TextColor3 = Color3.fromRGB(255, 255, 255)
    playButton.Parent = mainFrame
    
    local stopButton = Instance.new("TextButton")
    stopButton.Size = UDim2.new(0, 150, 0, 35)
    stopButton.Position = UDim2.new(0.5, -75, 0, 200)
    stopButton.Text = "Stop Animation"
    stopButton.BackgroundColor3 = Color3.fromRGB(160, 80, 80)
    stopButton.TextColor3 = Color3.fromRGB(255, 255, 255)
    stopButton.Parent = mainFrame
    
    local statusLabel = Instance.new("TextLabel")
    statusLabel.Size = UDim2.new(1, -40, 0, 60)
    statusLabel.Position = UDim2.new(0, 20, 0, 250)
    statusLabel.BackgroundTransparency = 1
    statusLabel.Text = "Enter Animation ID and click Play\nPlayer will be frozen during animation"
    statusLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
    statusLabel.TextWrapped = true
    statusLabel.TextSize = 14
    statusLabel.Parent = mainFrame
    
    local dragging = false
    local dragInput, dragStart, startPos
    
    local function update(input)
        local delta = input.Position - dragStart
        mainFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
    
    titleBar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            dragStart = input.Position
            startPos = mainFrame.Position
            
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)
    
    titleBar.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement then
            dragInput = input
        end
    end)
    
    UserInputService.InputChanged:Connect(function(input)
        if input == dragInput and dragging then
            update(input)
        end
    end)
    
    local cutsceneEnabled = false
    
    cutsceneCheckbox.MouseButton1Click:Connect(function()
        cutsceneEnabled = not cutsceneEnabled
        cutsceneCheckmark.Visible = cutsceneEnabled
        
        if cutsceneEnabled then
            cutsceneCheckbox.BackgroundColor3 = Color3.fromRGB(60, 160, 60)
            statusLabel.Text = "Cutscene Mode: ON\nPlayer + Clone will play animation"
        else
            cutsceneCheckbox.BackgroundColor3 = Color3.fromRGB(80, 80, 100)
            statusLabel.Text = "Cutscene Mode: OFF\nOnly player will play animation"
        end
    end)
    
    closeButton.MouseButton1Click:Connect(function()
        self:StopAnimation()
        screenGui:Destroy()
    end)
    
    playButton.MouseButton1Click:Connect(function()
        local animationId = animationInput.Text
        if animationId and animationId ~= "" and tonumber(animationId) then
            statusLabel.Text = "Loading animation..."
            playButton.Text = "Loading..."
            playButton.BackgroundColor3 = Color3.fromRGB(120, 120, 120)
            
            local success, message = self:PlayAnimation(animationId, cutsceneEnabled)
            
            if success then
                self.CurrentAnimationId = animationId
                
                if cutsceneEnabled then
                    statusLabel.Text = "Animation playing on Player and Clone\nPlayer is frozen - use Stop to unfreeze"
                else
                    statusLabel.Text = "Animation playing on Player\nPlayer is frozen - use Stop to unfreeze"
                end
                
                statusLabel.TextColor3 = Color3.fromRGB(100, 255, 100)
                playButton.Text = "Playing"
                playButton.BackgroundColor3 = Color3.fromRGB(60, 200, 60)
            else
                statusLabel.Text = "Error: " .. message
                statusLabel.TextColor3 = Color3.fromRGB(255, 100, 100)
                playButton.Text = "Error"
                playButton.BackgroundColor3 = Color3.fromRGB(200, 60, 60)
            end
        else
            statusLabel.Text = "Please enter a valid numeric Animation ID"
            statusLabel.TextColor3 = Color3.fromRGB(255, 100, 100)
        end
    end)
    
    stopButton.MouseButton1Click:Connect(function()
        self:StopAnimation()
        statusLabel.Text = "Animation stopped\nPlayer movement restored"
        statusLabel.TextColor3 = Color3.fromRGB(255, 200, 100)
        playButton.Text = "Play Animation"
        playButton.BackgroundColor3 = Color3.fromRGB(80, 160, 80)
    end)
    
    self.GUI = screenGui
    self.StatusLabel = statusLabel
end

function PlayerAnimationPlayer:Init()
    self:CreateGUI()
end

PlayerAnimationPlayer:Init()

print("Animation Player loaded")
print("Features:")
print("- Freezes player during animation")
print("- Cutscene mode creates player clone")
print("- Clone plays same animation as player")
