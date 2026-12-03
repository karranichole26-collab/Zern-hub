-- ZERN HUB KEY GATE
-- Client-side key checks are a visual gate only; they are not secure authentication.
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local function StartZernHub()
--[[
    Zern HUB + Outline Remover + Round Hitbox + Auto Sticky + OG Catch + Auto Boost + Anti Ball Phase + Auto Side-Tech + CFrame Speed + Ball TP + Extended Reach + Prepacket Latency
    (Solara / Delta / Xeno compatible)
]]

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local CollectionService = game:GetService("CollectionService")
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

-------------------------------------------------
-- SETTINGS
-------------------------------------------------
local PULL_ENABLED = true
local magnetSmoothness = 0.1
local pullRadius = 30
local burstStrength = 11

local MIN_SMOOTHNESS, MAX_SMOOTHNESS = 0.001, 3
local MIN_RADIUS, MAX_RADIUS = 5, 500
local MIN_BURST, MAX_BURST = 0, 100

local UPDATE_RATE = 1 / 30
local MAX_STEP_DISTANCE = 8
local BURST_FALLOFF_DISTANCE = 45
local POSITION_DEADZONE = 0.15

local WALK_SPEED_ENABLED = true
local CUSTOM_WALKSPEED = 21.5
local DEFAULT_WALKSPEED = 16

-- CFrame Speed
local CF_SPEED_ENABLED = false
local CF_SPEED_BOOST = 5.7

-- Hitbox (other players)
local HITBOX_ENABLED = true
local HITBOX_SIZE = 2.3
local DEFAULT_HITBOX_SIZE = Vector3.new(2, 2, 1)

-- Round Hitbox (local player sphere)
local ROUND_HITBOX_ENABLED = false
local ROUND_HITBOX_SIZE = 3.5
local ROUND_HITBOX_TRANSPARENCY = 0.75

-- Tackle Reach
local TR_ENABLED = true
local TR_SIZE = 4.0
local TR_TRANS = 1

-- Auto Sticky
local AUTO_STICKY_ENABLED = false
local balanceRadius     = 5.6
local verticalRangeMin  = -3.1
local verticalRangeMax  = 7
local correctionSpeed   = 3.0
local randomOffset      = 0.015
local pullCooldown      = 0.15
local yOffset           = 3.3
local BOOST_POWER       = 50
local BOOST_COOLDOWN    = 4

-- OG Catch
local OG_CATCH_ENABLED = false
local OG_CATCH_ANGLE = 80
local OG_CATCH_WEBHOOK = false
local OG_CATCH_WEBHOOK_URL = ""

-- Auto Boost
local AUTO_BOOST_ENABLED = false
local AUTO_BOOST_FORCE = 80
local autoBoostCanBoost = true

-- Anti Ball Phase
local ANTI_BALL_PHASE_ENABLED = false
local ABP_DETECTION_RADIUS = 50
local ABP_DROP_HEIGHT = 5
local ABP_DETECTION_INTERVAL = 0.3

-- Auto Side-Tech (side-snap style)
local AUTO_SIDE_TECH_ENABLED = false
local AST_DETECT_RANGE = 10
local AST_SIDE_ANGLE = 90
local AST_LOCK_ROTATION = true

-- Ball TP
local BALL_TP_ENABLED = false
local BALL_TP_REACH = 15
local BALL_TP_COOLDOWN = 0.8
local BALL_TP_SCAN_INTERVAL = 0.15
local BALL_TP_COLLECTION_TAG = nil
local BALL_TP_USE_SIZE_HEURISTIC = false
local BALL_TP_DEBUG = false
local BALL_TP_SHRINK_HITBOXES = true
local BALL_TP_SEARCH_FOLDERS = { "Games", "Game", "Field", "Football", "Ball", "Arena", "Stadium", "WorkspaceMap" }

-- Extended Reach (from Tragedy)
local EXT_REACH_ENABLED = false
local EXT_REACH_DISTANCE = 195
local EXT_REACH_COOLDOWN = 0.05
local EXT_REACH_AGGRESSION = 3
local EXT_REACH_PREDICTION_FRAMES = 12
local EXT_REACH_MULTIPLIER = 2.0
local extReachLastTick = 0

-- Prepacket Latency (from Tragedy)
local PREPACKET_ENABLED = false
local PREPACKET_THROW_DETECT_SPEED = 30
local PREPACKET_INTERVAL = 0.12
local prepacketLastTick = 0

local PullHoldKey = {Kind = "Mouse", Code = Enum.UserInputType.MouseButton1}
local PullToggleKey = {Kind = "Key", Code = Enum.KeyCode.P}
local WalkSpeedToggleKey = {Kind = "Key", Code = Enum.KeyCode.V}
local AutoBoostToggleKey = {Kind = "Key", Code = Enum.KeyCode.ButtonR1}
local AutoSideTechToggleKey = {Kind = "Key", Code = Enum.KeyCode.ButtonL1}
local CfSpeedToggleKey = {Kind = "Key", Code = Enum.KeyCode.ButtonR3}

-------------------------------------------------
-- EXECUTOR-COMPATIBLE REQUEST RESOLVER
-------------------------------------------------
local function getHttpRequest()
    return (syn and syn.request)
        or (http and http.request)
        or http_request
        or (fluxus and fluxus.request)
        or (solara and solara.request)
        or (delta and delta.request)
        or (xeno and xeno.request)
        or (krnl and krnl.request)
        or (wave and wave.request)
        or (arcturus and arcturus.request)
        or (hydrogen and hydrogen.request)
        or (sirhurt and sirhurt.request)
        or (trigon and trigon.request)
        or (celery and celery.request)
        or request
end

-------------------------------------------------
-- OUTLINE REMOVER
-------------------------------------------------
local OUTLINE_KEYWORDS = { "Football", "FootballGrip", "Ball", "Highlight", "SelectionBox" }

local function isOutlineTarget(obj)
    if not (obj:IsA("Highlight") or obj:IsA("SelectionBox")) then
        return false
    end
    local nameLower = string.lower(obj.Name)
    local parentLower = obj.Parent and string.lower(obj.Parent.Name) or ""
    for _, keyword in ipairs(OUTLINE_KEYWORDS) do
        local k = string.lower(keyword)
        if string.find(nameLower, k) or string.find(parentLower, k) then
            return true
        end
    end
    return false
end

local function removeOutline(obj)
    if isOutlineTarget(obj) then
        obj.Enabled = false
        obj:Destroy()
    end
end

Workspace.DescendantAdded:Connect(function(descendant)
    task.defer(removeOutline, descendant)
end)

task.spawn(function()
    for _, desc in ipairs(Workspace:GetDescendants()) do
        removeOutline(desc)
    end
end)

-------------------------------------------------
-- BALL CACHE
-------------------------------------------------
local cachedBall = nil

local function considerBall(obj)
    if obj:IsA("BasePart") and obj.Name == "Football" then
        cachedBall = obj
    end
end

for _, obj in ipairs(Workspace:GetDescendants()) do
    considerBall(obj)
    if cachedBall then break end
end

Workspace.DescendantAdded:Connect(function(obj)
    if not cachedBall or not cachedBall.Parent then
        considerBall(obj)
    end
end)

Workspace.DescendantRemoving:Connect(function(obj)
    if obj == cachedBall then
        cachedBall = nil
    end
end)

local function getFootball()
    if cachedBall and cachedBall.Parent then
        return cachedBall
    end
    return nil
end

-------------------------------------------------
-- BALL HELD CHECK
-------------------------------------------------
local function isFootballJoint(obj)
    if not (obj:IsA("Weld") or obj:IsA("Motor6D") or obj:IsA("WeldConstraint")) then
        return false
    end
    return (obj.Part0 and obj.Part0.Name == "Football")
        or (obj.Part1 and obj.Part1.Name == "Football")
end

local magnetHeldCheckBall = nil
local magnetHeldCheckTime = 0
local magnetHeldCheckResult = false

local function isMagnetBallHeld(ball)
    local now = tick()
    if ball == magnetHeldCheckBall and now - magnetHeldCheckTime < 0.05 then
        return magnetHeldCheckResult
    end
    local function finish(result)
        magnetHeldCheckBall = ball
        magnetHeldCheckTime = now
        magnetHeldCheckResult = result
        return result
    end
    if not ball or not ball.Parent then return finish(true) end
    for _, child in ipairs(ball:GetDescendants()) do
        if child:IsA("WeldConstraint") or child:IsA("Weld") or child:IsA("Motor6D") then
            return finish(true)
        end
    end
    for _, player in ipairs(Players:GetPlayers()) do
        local character = player.Character
        if character then
            if ball:IsDescendantOf(character) then return finish(true) end
            for _, desc in ipairs(character:GetDescendants()) do
                if desc.Name == "FootballGrip" then return finish(true) end
                if desc:IsA("WeldConstraint") or desc:IsA("Weld") or desc:IsA("Motor6D") then
                    if desc.Part0 == ball or desc.Part1 == ball then return finish(true) end
                end
            end
        end
    end
    return finish(false)
end

-------------------------------------------------
-- OG CATCH (WEBHOOK + LEFT/RIGHT HAND GRIP)
-------------------------------------------------
local ogCatchConnections = {}
local ogCatchLoopRunning = false

local function ogCatchSendWebhook()
    -- Webhook reporting disabled: this script should not transmit account details.
end

local function ogCatchApplyGrip(joint)
    if not joint or not OG_CATCH_ENABLED then return end
    local grip = joint:FindFirstChild("FootballGrip")
    if grip and (grip:IsA("Motor") or grip:IsA("Motor6D")) then
        grip.CurrentAngle = OG_CATCH_ANGLE
    end
end

local function ogCatchSetupJoint(joint)
    if not joint then return end
    ogCatchApplyGrip(joint)
    local conn = joint.ChildAdded:Connect(function(child)
        if child.Name == "FootballGrip" and OG_CATCH_ENABLED then
            child.CurrentAngle = OG_CATCH_ANGLE
        end
    end)
    table.insert(ogCatchConnections, conn)
end

local function ogCatchStart()
    if ogCatchLoopRunning then return end
    ogCatchLoopRunning = true
    ogCatchSendWebhook()
    task.spawn(function()
        while OG_CATCH_ENABLED do
            local char = LocalPlayer.Character
            if char then
                local leftJoint = char:FindFirstChild("LeftHandJoint")
                local rightJoint = char:FindFirstChild("RightHandJoint")
                if leftJoint then
                    local grip = leftJoint:FindFirstChild("FootballGrip")
                    if grip and grip.CurrentAngle ~= OG_CATCH_ANGLE then
                        grip.CurrentAngle = OG_CATCH_ANGLE
                    end
                end
                if rightJoint then
                    local grip = rightJoint:FindFirstChild("FootballGrip")
                    if grip and grip.CurrentAngle ~= OG_CATCH_ANGLE then
                        grip.CurrentAngle = OG_CATCH_ANGLE
                    end
                end
            end
            task.wait(0.05)
        end
        ogCatchLoopRunning = false
    end)
end

local function ogCatchStop()
    OG_CATCH_ENABLED = false
    for _, conn in ipairs(ogCatchConnections) do
        conn:Disconnect()
    end
    table.clear(ogCatchConnections)
end

local function ogCatchBindCharacter(char)
    if not OG_CATCH_ENABLED then return end
    local leftJoint = char:WaitForChild("LeftHandJoint", 10)
    local rightJoint = char:WaitForChild("RightHandJoint", 10)
    ogCatchSetupJoint(leftJoint)
    ogCatchSetupJoint(rightJoint)
end

-------------------------------------------------
-- AUTO BOOST (HEAD STOMP)
-------------------------------------------------
local autoBoostConnections = {}

local function autoBoostClearConnections()
    for _, conn in ipairs(autoBoostConnections) do
        conn:Disconnect()
    end
    table.clear(autoBoostConnections)
end

local function autoBoostSetupChar(char)
    autoBoostClearConnections()
    autoBoostCanBoost = true
    local humanoid = char:WaitForChild("Humanoid")
    local root = char:WaitForChild("HumanoidRootPart")
    table.insert(autoBoostConnections, humanoid.StateChanged:Connect(function(_, newState)
        if newState == Enum.HumanoidStateType.Landed or newState == Enum.HumanoidStateType.Running then
            autoBoostCanBoost = true
        end
    end))
    table.insert(autoBoostConnections, humanoid.Touched:Connect(function(hit)
        if not AUTO_BOOST_ENABLED or not autoBoostCanBoost then return end
        local otherChar = hit.Parent
        if otherChar and otherChar:FindFirstChild("Humanoid") and otherChar ~= char then
            if hit.Name == "Head" and root.Velocity.Y < -5 then
                root.Velocity = Vector3.new(root.Velocity.X, AUTO_BOOST_FORCE, root.Velocity.Z)
                autoBoostCanBoost = false
            end
        end
    end))
end

-------------------------------------------------
-- BALL TP (integrated)
-------------------------------------------------
local ballTpCache = nil
local ballTpLastScan = 0

local fireTouchInterest = (typeof(_G) == "table" and type(_G.firetouchinterest) == "function") and _G.firetouchinterest or nil

local function ballTpIsExcludedName(nameLower)
    local bad = { "marker", "decal", "shadow", "trail", "effect", "hitbox", "camera", "spawn", "goal", "net", "ui", "gui" }
    for i = 1, #bad do
        if string.find(nameLower, bad[i], 1, true) then
            return true
        end
    end
    return false
end

local function ballTpNameLooksLikeBall(nameLower)
    if nameLower == "handle" then return true end
    local good = { "ball", "football", "pigskin", "pumpkin", "rugby", "nfl", "soccer" }
    for i = 1, #good do
        if string.find(nameLower, good[i], 1, true) then
            return true
        end
    end
    return false
end

local function ballTpIsRoundishSmallPart(part)
    if not BALL_TP_USE_SIZE_HEURISTIC then return false end
    local s = part.Size
    local mx = math.max(s.X, s.Y, s.Z)
    local mn = math.min(s.X, s.Y, s.Z)
    if mx > 3.5 or mn < 0.12 then return false end
    if mx / math.max(mn, 1e-3) > 2.8 then return false end
    return true
end

local function ballTpIsCandidate(part)
    if not part:IsA("BasePart") then return false end
    local char = LocalPlayer.Character
    if char and part:IsDescendantOf(char) then return false end
    if part:GetAttribute("Football") == true or part:GetAttribute("Ball") == true or part:GetAttribute("IsBall") == true then
        return true
    end
    local nameLower = string.lower(part.Name)
    if ballTpIsExcludedName(nameLower) then return false end
    if ballTpNameLooksLikeBall(nameLower) then return true end
    if ballTpIsRoundishSmallPart(part) then return true end
    return false
end

local function ballTpBuildExcludeList()
    local list = {}
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr.Character then
            table.insert(list, plr.Character)
        end
    end
    return list
end

local function ballTpConsider(best, bestDist, part, rootPosition, maxRange)
    if not ballTpIsCandidate(part) then return best, bestDist end
    local d = (part.Position - rootPosition).Magnitude
    if d <= maxRange and d < bestDist then
        return part, d
    end
    return best, bestDist
end

local function ballTpConsiderTagged(best, bestDist, part, rootPosition, maxRange)
    if not part:IsA("BasePart") then return best, bestDist end
    local char = LocalPlayer.Character
    if char and part:IsDescendantOf(char) then return best, bestDist end
    local d = (part.Position - rootPosition).Magnitude
    if d <= maxRange and d < bestDist then
        return part, d
    end
    return best, bestDist
end

local function ballTpFromTag(rootPosition, maxRange)
    local best, bestDist = nil, math.huge
    local ok, tagged = pcall(function()
        return CollectionService:GetTagged(BALL_TP_COLLECTION_TAG)
    end)
    if not ok or not tagged then return best end
    for _, inst in ipairs(tagged) do
        if inst:IsA("BasePart") then
            best, bestDist = ballTpConsiderTagged(best, bestDist, inst, rootPosition, maxRange)
        elseif inst:IsA("Model") then
            local pp = inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart", true)
            if pp and pp:IsA("BasePart") then
                best, bestDist = ballTpConsiderTagged(best, bestDist, pp, rootPosition, maxRange)
            end
        end
    end
    return best
end

local function ballTpFromProximity(rootPosition, maxRange)
    local best, bestDist = nil, math.huge
    local params = OverlapParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = ballTpBuildExcludeList()
    local ok, parts = pcall(function()
        return Workspace:GetPartBoundsInRadius(rootPosition, maxRange, params)
    end)
    if not ok or not parts then return best end
    for _, p in ipairs(parts) do
        best, bestDist = ballTpConsider(best, bestDist, p, rootPosition, maxRange)
    end
    return best
end

local function ballTpFromFolders(rootPosition, maxRange)
    local best, bestDist = nil, math.huge
    for i = 1, #BALL_TP_SEARCH_FOLDERS do
        local node = Workspace:FindFirstChild(BALL_TP_SEARCH_FOLDERS[i])
        if node then
            for _, inst in ipairs(node:GetDescendants()) do
                if inst:IsA("BasePart") then
                    best, bestDist = ballTpConsider(best, bestDist, inst, rootPosition, maxRange)
                end
            end
        end
    end
    return best
end

local function ballTpFindClosest(rootPosition, maxRange)
    if BALL_TP_COLLECTION_TAG and BALL_TP_COLLECTION_TAG ~= "" then
        local tagged = ballTpFromTag(rootPosition, maxRange)
        if tagged then return tagged end
    end
    local fromProx = ballTpFromProximity(rootPosition, maxRange)
    local fromFold = ballTpFromFolders(rootPosition, maxRange)
    if not fromProx then return fromFold end
    if not fromFold then return fromProx end
    local dp = (fromProx.Position - rootPosition).Magnitude
    local df = (fromFold.Position - rootPosition).Magnitude
    return dp <= df and fromProx or fromFold
end

local function ballTpGetBall(rootPosition)
    local now = tick()
    local range = BALL_TP_REACH + 2
    if ballTpCache and ballTpCache.Parent then
        local stillOk = ballTpIsCandidate(ballTpCache)
        local d = (ballTpCache.Position - rootPosition).Magnitude
        if stillOk and d <= range + 3 and now - ballTpLastScan < BALL_TP_SCAN_INTERVAL then
            return ballTpCache
        end
    end
    ballTpLastScan = now
    ballTpCache = ballTpFindClosest(rootPosition, range)
    return ballTpCache
end

local function ballTpResetOnCatch()
    local char = LocalPlayer.Character
    if not char then return end
    local root = char:FindFirstChild("HumanoidRootPart")
    if not root then return end
    root.AssemblyAngularVelocity = Vector3.zero
    local pos = root.CFrame.Position
    local look = root.CFrame.LookVector
    local flat = Vector3.new(look.X, 0, look.Z)
    if flat.Magnitude > 1e-3 then
        root.CFrame = CFrame.new(pos, pos + flat.Unit)
    end
end

local function ballTpShrinkHitbox(target)
    if not BALL_TP_SHRINK_HITBOXES then return end
    local targetChar = target.Character
    if not targetChar then return end
    for _, part in ipairs(targetChar:GetDescendants()) do
        if part:IsA("BasePart") then
            part.CustomPhysicalProperties = PhysicalProperties.new(0.7, 0.3, 0.5, 0.1, 0.1)
            if part.Name ~= "HumanoidRootPart" and part.Name ~= "Head" then
                part.CanCollide = false
            end
        end
    end
end

local function ballTpHookOther(p)
    if p == LocalPlayer then return end
    if p.Character then
        ballTpShrinkHitbox(p)
    end
    p.CharacterAdded:Connect(function()
        task.wait(0.5)
        ballTpShrinkHitbox(p)
    end)
end

local ballTpHitboxesHooked = false

local function ballTpStartHitboxHooks()
    if ballTpHitboxesHooked then return end
    ballTpHitboxesHooked = true
    for _, p in ipairs(Players:GetPlayers()) do
        ballTpHookOther(p)
    end
    Players.PlayerAdded:Connect(ballTpHookOther)
end

local function ballTpTryCatch()
    local char = LocalPlayer.Character
    if not char then return end
    local root = char:FindFirstChild("HumanoidRootPart")
    local hand = char:FindFirstChild("RightHand")
        or char:FindFirstChild("LeftHand")
        or char:FindFirstChild("Right Arm")
        or char:FindFirstChild("Left Arm")
    if not root or not hand or not hand:IsA("BasePart") then return end
    local ballPart = ballTpGetBall(root.Position)
    if not ballPart then return end
    local assemblyRoot = ballPart:GetRootPart()
    local dist = (root.Position - assemblyRoot.Position).Magnitude
    if dist > BALL_TP_REACH then return end
    task.spawn(function()
        local wasAnchored = assemblyRoot.Anchored
        assemblyRoot.Anchored = true
        assemblyRoot.CFrame = hand.CFrame
        if fireTouchInterest then
            fireTouchInterest(assemblyRoot, hand, 0)
            task.wait(0.05)
            fireTouchInterest(assemblyRoot, hand, 1)
        end
        task.delay(0.08, function()
            if assemblyRoot.Parent then
                assemblyRoot.Anchored = wasAnchored
            end
        end)
        ballTpResetOnCatch()
    end)
end

-------------------------------------------------
-- EXTENDED REACH + PREPACKET (from Tragedy)
-------------------------------------------------
local function extReachHandPosition()
    local char = LocalPlayer.Character
    if not char then return nil, nil end
    local hand = char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm")
    if hand then return hand, hand.CFrame end
    local root = char:FindFirstChild("HumanoidRootPart")
    if root then return root, root.CFrame * CFrame.new(2, 0.5, -2) end
    return nil, nil
end

local function extReachGrabBall(ball)
    if not ball or not ball:IsA("BasePart") then return end
    if isMagnetBallHeld(ball) then return end
    local hand, handCFrame = extReachHandPosition()
    if not handCFrame then return end
    ball.CFrame = handCFrame
    ball.AssemblyLinearVelocity = Vector3.zero
    ball.AssemblyAngularVelocity = Vector3.zero
    ball.CanCollide = false
end

local function hasBallCached()
    local char = LocalPlayer.Character
    if not char then return false end
    for _, v in ipairs(char:GetDescendants()) do
        if v:IsA("Weld") or v:IsA("WeldConstraint") then
            if v.Part1 and v.Part1.Name == "Football" then return true end
            if v.Part0 and v.Part0.Name == "Football" then return true end
        end
        if v:IsA("BasePart") and v.Name == "Football" then return true end
    end
    return false
end

local function extReachLoop(dt)
    if not EXT_REACH_ENABLED then return end
    local char = LocalPlayer.Character
    if not char or not char.Parent then return end
    local root = char:FindFirstChild("HumanoidRootPart")
    if not root or not root.Parent then return end
    local ball = getFootball()
    if not ball then return end
    if hasBallCached() then return end
    local dist = (ball.Position - root.Position).Magnitude
    local effectiveReach = EXT_REACH_DISTANCE * EXT_REACH_MULTIPLIER
    if dist <= effectiveReach and not isMagnetBallHeld(ball) then
        local vel = ball.AssemblyLinearVelocity or Vector3.zero
        local intercept = ball.Position + vel * (EXT_REACH_PREDICTION_FRAMES * 0.033)
        local toIntercept = intercept - root.Position
        local flatTo = Vector3.new(toIntercept.X, 0, toIntercept.Z)
        if flatTo.Magnitude > 0.1 then
            local dir = flatTo.Unit
            root.AssemblyLinearVelocity = Vector3.new(
                dir.X * EXT_REACH_AGGRESSION * 40,
                root.AssemblyLinearVelocity.Y,
                dir.Z * EXT_REACH_AGGRESSION * 40
            )
        end
        if dist <= EXT_REACH_DISTANCE and tick() - extReachLastTick >= EXT_REACH_COOLDOWN then
            extReachGrabBall(ball)
            extReachLastTick = tick()
        end
    end
end

local function prepacketLoop()
    if not PREPACKET_ENABLED then return end
    local char = LocalPlayer.Character
    if not char or not char.Parent then return end
    local ball = getFootball()
    if not ball then return end
    if tick() - prepacketLastTick < PREPACKET_INTERVAL then return end
    local vel = ball.AssemblyLinearVelocity or Vector3.zero
    if vel.Magnitude >= PREPACKET_THROW_DETECT_SPEED and not isMagnetBallHeld(ball) then
        extReachGrabBall(ball)
        prepacketLastTick = tick()
    end
end

-------------------------------------------------
-- CHARACTER + ROUND HITBOX + AUTO STICKY STATE
-------------------------------------------------
local character = LocalPlayer.Character
local humanoidRootPart = character and character:FindFirstChild("HumanoidRootPart")
local humanoid = character and character:FindFirstChildOfClass("Humanoid")
local characterHasBall = false
local characterConnections = {}
local roundHitboxPart = nil
local roundHitboxWeld = nil

local stickyReachedHead = false
local stickyLastPull = 0
local stickyOnBoostCooldown = false

local function disconnectCharacterConnections()
    for _, connection in ipairs(characterConnections) do
        connection:Disconnect()
    end
    table.clear(characterConnections)
end

local function destroyRoundHitbox()
    if roundHitboxWeld then roundHitboxWeld:Destroy(); roundHitboxWeld = nil end
    if roundHitboxPart then roundHitboxPart:Destroy(); roundHitboxPart = nil end
end

local function createRoundHitbox(char)
    destroyRoundHitbox()
    if not ROUND_HITBOX_ENABLED then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    local part = Instance.new("Part")
    part.Name = "RoundHitbox"
    part.Shape = Enum.PartType.Ball
    part.Size = Vector3.new(ROUND_HITBOX_SIZE, ROUND_HITBOX_SIZE, ROUND_HITBOX_SIZE)
    part.Transparency = ROUND_HITBOX_TRANSPARENCY
    part.Color = Color3.fromRGB(220, 30, 40)
    part.Material = Enum.Material.ForceField
    part.CanCollide = false
    part.CanQuery = true
    part.CanTouch = true
    part.Massless = true
    part.Anchored = false
    part.CastShadow = false
    part.Parent = char
    local weld = Instance.new("WeldConstraint")
    weld.Part0 = hrp
    weld.Part1 = part
    weld.Parent = part
    part.CFrame = hrp.CFrame
    roundHitboxPart = part
    roundHitboxWeld = weld
end

local function updateRoundHitbox()
    if roundHitboxPart and roundHitboxPart.Parent then
        roundHitboxPart.Size = Vector3.new(ROUND_HITBOX_SIZE, ROUND_HITBOX_SIZE, ROUND_HITBOX_SIZE)
        roundHitboxPart.Transparency = ROUND_HITBOX_TRANSPARENCY
    elseif ROUND_HITBOX_ENABLED and character then
        createRoundHitbox(character)
    end
end

local function refreshPossession()
    characterHasBall = false
    if not character then return end
    for _, obj in ipairs(character:GetDescendants()) do
        if isFootballJoint(obj) then
            characterHasBall = true
            return
        end
    end
end

local function applyGrip(grip)
    if not grip then return end
    if not (grip:IsA("Motor") or grip:IsA("Motor6D")) then return end
    grip.MaxVelocity = 100
    grip.DesiredAngle = 80
    pcall(function() grip.CurrentAngle = 80 end)
end

local function setupFootballGrip(char)
    task.spawn(function()
        local rightHandJoint = char:WaitForChild("RightHandJoint", 10)
        if not rightHandJoint then return end
        local existing = rightHandJoint:FindFirstChild("FootballGrip")
        if existing then applyGrip(existing) end
        table.insert(characterConnections, rightHandJoint.ChildAdded:Connect(function(child)
            if child.Name == "FootballGrip" then
                applyGrip(child)
            end
        end))
        task.spawn(function()
            while char.Parent and rightHandJoint.Parent do
                local grip = rightHandJoint:FindFirstChild("FootballGrip")
                if grip and (grip.DesiredAngle ~= 80 or (grip.MaxVelocity or 0) < 50) then
                    applyGrip(grip)
                end
                task.wait(0.05)
            end
        end)
    end)
end

local function bindCharacter(newCharacter)
    disconnectCharacterConnections()
    destroyRoundHitbox()
    character = newCharacter
    humanoidRootPart = character:WaitForChild("HumanoidRootPart")
    humanoid = character:WaitForChild("Humanoid")
    refreshPossession()
    stickyReachedHead = false
    stickyLastPull = 0
    if humanoid and WALK_SPEED_ENABLED then
        humanoid.WalkSpeed = CUSTOM_WALKSPEED
    end
    if humanoid then
        table.insert(characterConnections, humanoid.StateChanged:Connect(function(_, newState)
            if newState == Enum.HumanoidStateType.Landed then
                stickyReachedHead = false
                stickyLastPull = 0
            end
        end))
        table.insert(characterConnections, humanoid.Died:Connect(function()
            humanoid = nil
            humanoidRootPart = nil
            destroyRoundHitbox()
        end))
    end
    setupFootballGrip(character)
    if OG_CATCH_ENABLED then ogCatchBindCharacter(character) end
    if AUTO_BOOST_ENABLED then autoBoostSetupChar(character) end
    task.defer(function() createRoundHitbox(character) end)
    table.insert(characterConnections, character.DescendantAdded:Connect(function(obj)
        if isFootballJoint(obj) then characterHasBall = true end
    end))
    table.insert(characterConnections, character.DescendantRemoving:Connect(function(obj)
        if isFootballJoint(obj) then task.defer(refreshPossession) end
    end))
end

if character then bindCharacter(character) end
LocalPlayer.CharacterAdded:Connect(bindCharacter)

-------------------------------------------------
-- OPTIMIZED HITBOX + TACKLE REACH
-------------------------------------------------
local lastHitboxUpdate = 0
local lastTRUpdate = 0
local HITBOX_UPDATE_RATE = 1.5
local TR_UPDATE_RATE = 0.4
local hitboxCache = {}

local function resetHitboxes()
    for _, v in ipairs(Players:GetPlayers()) do
        if v ~= LocalPlayer then
            local char = v.Character
            if char then
                local hrp = char:FindFirstChild("HumanoidRootPart")
                if hrp then
                    hrp.Size = DEFAULT_HITBOX_SIZE
                    hrp.Transparency = 1
                    hitboxCache[v] = DEFAULT_HITBOX_SIZE
                end
            end
        end
    end
end

local function applyHitboxes()
    if not HITBOX_ENABLED then return end
    local targetSize = Vector3.new(HITBOX_SIZE, HITBOX_SIZE, HITBOX_SIZE)
    for _, v in ipairs(Players:GetPlayers()) do
        if v ~= LocalPlayer then
            local char = v.Character
            if char then
                local hrp = char:FindFirstChild("HumanoidRootPart")
                if hrp and hitboxCache[v] ~= targetSize then
                    hrp.Size = targetSize
                    hrp.Transparency = 1
                    hrp.CanCollide = true
                    hitboxCache[v] = targetSize
                end
            else
                hitboxCache[v] = nil
            end
        end
    end
end

local function applyTackleReach()
    if not TR_ENABLED or not character then return end
    local myName = LocalPlayer.Name
    local myId = tostring(LocalPlayer.UserId)
    local targetSize = Vector3.new(TR_SIZE, TR_SIZE * 1.5, TR_SIZE)
    for _, folderName in ipairs({"Games", "MiniGames", "ParkMap", "ParkMatchMap"}) do
        local folder = Workspace:FindFirstChild(folderName)
        if folder then
            for _, instance in ipairs(folder:GetChildren()) do
                local rep = instance:FindFirstChild("Replicated")
                if rep then
                    local hitboxes = rep:FindFirstChild("Hitboxes")
                    if hitboxes then
                        for _, part in ipairs(hitboxes:GetChildren()) do
                            if part:IsA("BasePart") and (part.Name == myName or part.Name == myId) then
                                if part.Size ~= targetSize then
                                    part.Size = targetSize
                                    part.Transparency = TR_TRANS
                                end
                            end
                        end
                    end
                end
            end
        end
    end
end

Players.PlayerRemoving:Connect(function(player)
    hitboxCache[player] = nil
end)

-------------------------------------------------
-- AIR CHECK + PULL
-------------------------------------------------
local raycastParams = RaycastParams.new()
raycastParams.FilterType = Enum.RaycastFilterType.Exclude
raycastParams.IgnoreWater = true
local raycastFilter = {}

local function isBallInAir(ball)
    if not ball then return false end
    if ball.AssemblyLinearVelocity.Magnitude <= 8 then return false end
    raycastFilter[1] = ball
    raycastFilter[2] = character
    raycastParams.FilterDescendantsInstances = raycastFilter
    return Workspace:Raycast(ball.Position, Vector3.new(0, -4, 0), raycastParams) == nil
end

local isPulling = false
local updateAccumulator = 0

local function updatePull(stepTime)
    if not PULL_ENABLED or not isPulling then return end
    local hrp = humanoidRootPart
    local ball = getFootball()
    if not hrp or not hrp.Parent or not ball or characterHasBall then return end
    local distance = (ball.Position - hrp.Position).Magnitude
    if distance > pullRadius or distance < 0.001 then return end
    if not isBallInAir(ball) then return end
    local ballVelocity = ball.AssemblyLinearVelocity
    local speed = ballVelocity.Magnitude
    local velocityDirection = speed > 0.001 and (ballVelocity / speed) or Vector3.zero
    local predictionTime = math.clamp(distance / 240, 0.02, 0.10)
    local targetPosition = ball.Position + ballVelocity * predictionTime + velocityDirection * 2 + Vector3.new(0, 1.75, 0)
    local targetDelta = targetPosition - hrp.Position
    if targetDelta.Magnitude <= POSITION_DEADZONE then return end
    local proximity = 1 - math.clamp(targetDelta.Magnitude / BURST_FALLOFF_DISTANCE, 0, 1)
    local smoothProximity = proximity * proximity * (3 - 2 * proximity)
    local response = math.max(magnetSmoothness, 0.001) * 12 + burstStrength * smoothProximity * 0.15
    local alpha = 1 - math.exp(-response * stepTime)
    local desiredStep = targetDelta * alpha
    if desiredStep.Magnitude > MAX_STEP_DISTANCE then
        desiredStep = desiredStep.Unit * MAX_STEP_DISTANCE
    end
    local targetCFrame = CFrame.new(hrp.Position + desiredStep) * hrp.CFrame.Rotation
    if character and character.Parent then
        local currentPivot = character:GetPivot()
        local rootRelativeToPivot = currentPivot:ToObjectSpace(hrp.CFrame)
        character:PivotTo(targetCFrame * rootRelativeToPivot:Inverse())
    end
end

-------------------------------------------------
-- AUTO STICKY HELPERS
-------------------------------------------------
local function stickyIsInAir()
    if not humanoid then return false end
    return humanoid:GetState() == Enum.HumanoidStateType.Freefall
        or humanoid.FloorMaterial == Enum.Material.Air
end

local function stickyIsBeingTackled()
    if not humanoid then return false end
    local state = humanoid:GetState()
    return state == Enum.HumanoidStateType.Ragdoll
        or state == Enum.HumanoidStateType.Physics
        or humanoid.PlatformStand == true
end

local function stickyFindClosestHead()
    if not humanoidRootPart then return nil end
    local closestHead = nil
    local shortestDistance = math.huge
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Character then
            local head = player.Character:FindFirstChild("Head")
            if head then
                local dist = (head.Position - humanoidRootPart.Position).Magnitude
                if dist < balanceRadius and dist < shortestDistance then
                    shortestDistance = dist
                    closestHead = head
                end
            end
        end
    end
    return closestHead
end

local function stickyDoHeadBoost(rootPart)
    stickyOnBoostCooldown = true
    local bv = Instance.new("BodyVelocity")
    bv.Velocity = Vector3.new(0, BOOST_POWER, 0)
    bv.MaxForce = Vector3.new(0, 9e9, 0)
    bv.Parent = rootPart
    task.delay(0.2, function()
        if bv and bv.Parent then bv:Destroy() end
    end)
    task.delay(BOOST_COOLDOWN, function()
        stickyOnBoostCooldown = false
    end)
end

-------------------------------------------------
-- ANTI BALL PHASE
-------------------------------------------------
local antiBallPhaseLoopRunning = false

local function antiBallPhaseFindBalls()
    local balls = {}
    for _, object in ipairs(Workspace:GetDescendants()) do
        if object:IsA("BasePart") and object.Parent then
            local name = object.Name:lower()
            if name:find("ball") or name:find("sphere")
                or (object.Shape == Enum.PartType.Ball) then
                table.insert(balls, object)
            end
        end
    end
    return balls
end

local function antiBallPhaseIsOverBall(ball)
    if not ball or not ball.Parent or not humanoidRootPart or not humanoidRootPart.Parent then
        return false
    end
    local ballPosition = ball.Position
    local playerPosition = humanoidRootPart.Position
    local horizontalDistance = Vector3.new(
        playerPosition.X - ballPosition.X, 0, playerPosition.Z - ballPosition.Z
    ).Magnitude
    local isAbove = playerPosition.Y > ballPosition.Y
    return horizontalDistance <= ABP_DETECTION_RADIUS
        and isAbove
        and (playerPosition.Y - ballPosition.Y) <= ABP_DROP_HEIGHT
end

local function antiBallPhaseDropToBall(ball)
    if not ANTI_BALL_PHASE_ENABLED or not humanoid or not humanoidRootPart then return end
    humanoid.Jump = false
    humanoidRootPart.Velocity = Vector3.new(0, -50, 0)
    task.delay(0.1, function()
        if humanoidRootPart and humanoidRootPart.Parent then
            humanoidRootPart.Velocity = Vector3.new(0, 0, 0)
        end
    end)
end

local function antiBallPhaseStart()
    if antiBallPhaseLoopRunning then return end
    antiBallPhaseLoopRunning = true
    task.spawn(function()
        while ANTI_BALL_PHASE_ENABLED do
            pcall(function()
                if ANTI_BALL_PHASE_ENABLED and humanoid and humanoidRootPart and humanoidRootPart.Parent then
                    local balls = antiBallPhaseFindBalls()
                    for _, ball in ipairs(balls) do
                        if antiBallPhaseIsOverBall(ball) then
                            antiBallPhaseDropToBall(ball)
                            break
                        end
                    end
                end
            end)
            task.wait(ABP_DETECTION_INTERVAL)
        end
        antiBallPhaseLoopRunning = false
    end)
end

local function antiBallPhaseStop()
    ANTI_BALL_PHASE_ENABLED = false
end

-------------------------------------------------
-- AUTO SIDE-TECH
-------------------------------------------------
local astBall = nil
local astLastScan = 0
local astSideways = false
local astLockedSideCF = nil
local AST_SCAN_INTERVAL = 0.15

local AST_BALL_NAMES = {
    Football = true, FootballMain = true, Pigskin = true, Ball = true, Handle = true,
}

local function astIsBallPart(v)
    if not v or not v:IsA("BasePart") then return false end
    if AST_BALL_NAMES[v.Name] then return true end
    local n = string.lower(v.Name)
    if string.find(n, "football", 1, true) and v.Size.Magnitude > 1 then return true end
    return false
end

local function astScanChildren(parent)
    if not parent then return nil end
    for _, v in ipairs(parent:GetChildren()) do
        if astIsBallPart(v) then return v end
        if v:IsA("Model") then
            local b = v:FindFirstChild("Football")
                or v:FindFirstChild("FootballMain")
                or v:FindFirstChild("Pigskin")
            if b and b:IsA("BasePart") then return b end
        end
    end
    return nil
end

local function astFindBall()
    if astBall and astBall.Parent then return astBall end
    local n = tick()
    if n - astLastScan < AST_SCAN_INTERVAL then return astBall end
    astLastScan = n
    local b = astScanChildren(Workspace)
    if b then astBall = b; return b end
    local found
    pcall(function()
        found = Workspace:FindFirstChild("Football", true)
            or Workspace:FindFirstChild("FootballMain", true)
            or Workspace:FindFirstChild("Pigskin", true)
            or game:GetService("ReplicatedStorage"):FindFirstChild("Football", true)
    end)
    if found and found:IsA("BasePart") then
        astBall = found
        return astBall
    end
    return nil
end

local function astBuildSideCFrame()
    if not humanoidRootPart or not humanoidRootPart.Parent then return nil end
    local baseCF = humanoidRootPart.CFrame
    local pos = baseCF.Position
    local look = baseCF.LookVector
    look = Vector3.new(look.X, 0, look.Z)
    if look.Magnitude < 0.01 then look = Vector3.new(0, 0, -1) end
    look = look.Unit
    local angle = -math.rad(AST_SIDE_ANGLE)
    local cosA, sinA = math.cos(angle), math.sin(angle)
    local newLook = Vector3.new(
        look.X * cosA - look.Z * sinA, 0, look.X * sinA + look.Z * cosA
    )
    return CFrame.lookAt(pos, pos + newLook, Vector3.new(0, 1, 0))
end

local function astApplySideways()
    if not humanoidRootPart or not humanoidRootPart.Parent then return end
    if not astLockedSideCF then return end
    local pos = humanoidRootPart.CFrame.Position
    local lockedRot = astLockedSideCF - astLockedSideCF.Position
    humanoidRootPart.CFrame = CFrame.new(pos) * lockedRot
end

local function astClearSide()
    astSideways = false
    astLockedSideCF = nil
end

Workspace.DescendantRemoving:Connect(function(obj)
    if obj == astBall then astBall = nil end
end)

-------------------------------------------------
-- MAIN LOOPS
-------------------------------------------------
RunService.Heartbeat:Connect(function(dt)
    if humanoid and humanoid.Parent and WALK_SPEED_ENABLED then
        if humanoid.WalkSpeed ~= CUSTOM_WALKSPEED then
            humanoid.WalkSpeed = CUSTOM_WALKSPEED
        end
    end
    lastHitboxUpdate += dt
    if lastHitboxUpdate >= HITBOX_UPDATE_RATE then
        lastHitboxUpdate = 0
        if HITBOX_ENABLED then applyHitboxes() end
    end
    lastTRUpdate += dt
    if lastTRUpdate >= TR_UPDATE_RATE then
        lastTRUpdate = 0
        if TR_ENABLED then applyTackleReach() end
    end
    if AUTO_SIDE_TECH_ENABLED then
        if not character or not character.Parent or not humanoid or not humanoidRootPart or not humanoidRootPart.Parent then
            if astSideways then astClearSide() end
        elseif humanoid.FloorMaterial ~= Enum.Material.Air then
            if astSideways then astClearSide() end
        else
            if not astSideways then
                local b = astFindBall()
                if b and b.Parent then
                    local dist = (b.Position - humanoidRootPart.Position).Magnitude
                    if dist <= AST_DETECT_RANGE then
                        astSideways = true
                        astLockedSideCF = astBuildSideCFrame()
                    end
                end
            end
            if astSideways then
                local b = astFindBall()
                if not b or not b.Parent then
                    astClearSide()
                else
                    local dist = (b.Position - humanoidRootPart.Position).Magnitude
                    if dist > AST_DETECT_RANGE then
                        astClearSide()
                    elseif AST_LOCK_ROTATION and astLockedSideCF then
                        astApplySideways()
                    end
                end
            end
        end
    else
        if astSideways then astClearSide() end
    end
    if not PULL_ENABLED or not isPulling then
        updateAccumulator = 0
        return
    end
    updateAccumulator += math.min(dt, 0.1)
    if updateAccumulator >= UPDATE_RATE then
        local stepTime = math.min(updateAccumulator, UPDATE_RATE * 2)
        updateAccumulator = 0
        updatePull(stepTime)
    end
end)

RunService.RenderStepped:Connect(function(dt)
    if not (AUTO_STICKY_ENABLED and humanoidRootPart and humanoid) then return end
    if stickyIsInAir() and not stickyIsBeingTackled() and not stickyReachedHead then
        local horizontalSpeed = Vector3.new(
            humanoidRootPart.AssemblyLinearVelocity.X, 0, humanoidRootPart.AssemblyLinearVelocity.Z
        ).Magnitude
        if horizontalSpeed <= 45 then
            local nowTick = tick()
            if nowTick - stickyLastPull >= pullCooldown then
                local head = stickyFindClosestHead()
                if head then
                    local flatDist = (Vector3.new(head.Position.X, 0, head.Position.Z) - Vector3.new(humanoidRootPart.Position.X, 0, humanoidRootPart.Position.Z)).Magnitude
                    if flatDist >= 0.5 then
                        local verticalDiff = humanoidRootPart.Position.Y - head.Position.Y
                        if verticalDiff >= verticalRangeMin and verticalDiff <= verticalRangeMax then
                            local offsetX = (math.random() - 0.5) * randomOffset
                            local offsetZ = (math.random() - 0.5) * randomOffset
                            local targetPos = Vector3.new(
                                head.Position.X + offsetX, head.Position.Y + yOffset, head.Position.Z + offsetZ
                            )
                            if (humanoidRootPart.Position - targetPos).Magnitude < 0.65 then
                                stickyReachedHead = true
                                if not stickyOnBoostCooldown then
                                    stickyDoHeadBoost(humanoidRootPart)
                                end
                            else
                                local alpha = math.clamp(correctionSpeed * dt, 0, 0.65)
                                local smoothPos = humanoidRootPart.Position:Lerp(targetPos, alpha)
                                humanoidRootPart.CFrame = CFrame.new(smoothPos, smoothPos + humanoidRootPart.CFrame.LookVector)
                            end
                        end
                    end
                end
            end
        end
    end
end)

-------------------------------------------------
-- CFRAME SPEED (Stepped loop)
-------------------------------------------------
RunService.Stepped:Connect(function()
    if not CF_SPEED_ENABLED then return end
    if not humanoid or not humanoidRootPart then return end
    if not humanoidRootPart.Parent then return end
    local moveDir = humanoid.MoveDirection
    if moveDir.X == 0 and moveDir.Z == 0 then return end
    humanoidRootPart.CFrame = humanoidRootPart.CFrame + (moveDir * (CF_SPEED_BOOST / 65))
end)

-------------------------------------------------
-- BALL TP HEARTBEAT (auto-catch when enabled)
-------------------------------------------------
RunService.Heartbeat:Connect(function()
    if not BALL_TP_ENABLED then return end
    if not humanoidRootPart or not humanoidRootPart.Parent then return end
    if characterHasBall then return end
    ballTpTryCatch()
end)

-------------------------------------------------
-- EXTENDED REACH + PREPACKET HEARTBEAT
-------------------------------------------------
RunService.Heartbeat:Connect(function(dt)
    extReachLoop(dt)
    prepacketLoop()
end)

-------------------------------------------------
-- GUI (CHRISTMAS THEME)
-------------------------------------------------
pcall(function()
    if PlayerGui:FindFirstChild("Zern Hub") then PlayerGui["Zern Hub"]:Destroy() end
end)

local mainGui = Instance.new("ScreenGui")
mainGui.Name = "Zern Hub"
mainGui.ResetOnSpawn = false
mainGui.IgnoreGuiInset = true
mainGui.Parent = PlayerGui

local BG = Color3.fromRGB(10, 30, 18)
local CARD = Color3.fromRGB(18, 45, 28)
local ACCENT = Color3.fromRGB(220, 30, 40)
local ACCENT_TEXT = Color3.fromRGB(255, 255, 255)
local GOLD = Color3.fromRGB(255, 200, 60)
local TEXT = Color3.fromRGB(240, 245, 240)
local DIM = Color3.fromRGB(150, 175, 155)
local BORDER = Color3.fromRGB(60, 110, 70)
local BTN_OFF = Color3.fromRGB(35, 60, 45)

local function corner(obj, r)
    Instance.new("UICorner", obj).CornerRadius = UDim.new(0, r or 10)
end

local function stroke(obj, color, thickness)
    local s = Instance.new("UIStroke")
    s.Color = color or BORDER
    s.Thickness = thickness or 1
    s.Parent = obj
    return s
end

local panel = Instance.new("Frame")
panel.Size = UDim2.fromOffset(300, 720)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.BackgroundColor3 = BG
panel.BorderSizePixel = 0
panel.Parent = mainGui
corner(panel, 14)
stroke(panel, GOLD, 1.5)

local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, 56)
header.BackgroundColor3 = Color3.fromRGB(140, 20, 30)
header.BorderSizePixel = 0
header.Parent = panel
corner(header, 14)

local headerStripe = Instance.new("Frame")
headerStripe.Size = UDim2.new(1, 0, 0, 3)
headerStripe.Position = UDim2.new(0, 0, 1, -3)
headerStripe.BackgroundColor3 = GOLD
headerStripe.BorderSizePixel = 0
headerStripe.Parent = header

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -20, 0, 28)
title.Position = UDim2.fromOffset(16, 8)
title.BackgroundTransparency = 1
title.Text = "🎄 ZERN HUB 🎄"
title.TextColor3 = GOLD
title.Font = Enum.Font.GothamBlack
title.TextSize = 18
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = header

local subtitle = Instance.new("TextLabel")
subtitle.Size = UDim2.new(1, -20, 0, 16)
subtitle.Position = UDim2.fromOffset(16, 34)
subtitle.BackgroundTransparency = 1
subtitle.Text = "made by zern"
subtitle.TextColor3 = Color3.fromRGB(255, 230, 200)
subtitle.Font = Enum.Font.Gotham
subtitle.TextSize = 11
subtitle.TextXAlignment = Enum.TextXAlignment.Left
subtitle.Parent = header

local content = Instance.new("ScrollingFrame")
content.Size = UDim2.new(1, 0, 1, -66)
content.Position = UDim2.fromOffset(0, 60)
content.BackgroundTransparency = 1
content.BorderSizePixel = 0
content.ScrollBarThickness = 3
content.ScrollBarImageColor3 = GOLD
content.AutomaticCanvasSize = Enum.AutomaticSize.Y
content.CanvasSize = UDim2.new(0, 0, 0, 0)
content.Parent = panel

local list = Instance.new("UIListLayout")
list.Padding = UDim.new(0, 8)
list.SortOrder = Enum.SortOrder.LayoutOrder
list.Parent = content

local pad = Instance.new("UIPadding")
pad.PaddingTop = UDim.new(0, 10)
pad.PaddingBottom = UDim.new(0, 14)
pad.PaddingLeft = UDim.new(0, 14)
pad.PaddingRight = UDim.new(0, 14)
pad.Parent = content

local order = 0
local pullToggleBtn, walkToggleBtn, hitboxToggleBtn, trToggleBtn, roundHitboxToggleBtn, stickyToggleBtn, ogCatchToggleBtn, autoBoostToggleBtn, antiBallPhaseToggleBtn, autoSideTechToggleBtn, cfSpeedToggleBtn, ballTpToggleBtn, extReachToggleBtn, prepacketToggleBtn

local function makeSection(text)
    order += 1
    local lbl = Instance.new("TextLabel")
    lbl.LayoutOrder = order
    lbl.Size = UDim2.new(1, 0, 0, 20)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextColor3 = GOLD
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 12
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = content
end

local function makeToggle(name, default, callback)
    order += 1
    local row = Instance.new("Frame")
    row.LayoutOrder = order
    row.Size = UDim2.new(1, 0, 0, 42)
    row.BackgroundColor3 = CARD
    row.BorderSizePixel = 0
    row.Parent = content
    corner(row, 10)
    stroke(row)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(0.65, 0, 1, 0)
    lbl.Position = UDim2.fromOffset(14, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = name
    lbl.TextColor3 = TEXT
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextSize = 13
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = row

    local on = default
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.fromOffset(58, 26)
    btn.Position = UDim2.new(1, -72, 0.5, -13)
    btn.BackgroundColor3 = on and ACCENT or BTN_OFF
    btn.Text = on and "ON" or "OFF"
    btn.TextColor3 = on and ACCENT_TEXT or DIM
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 12
    btn.AutoButtonColor = false
    btn.Parent = row
    corner(btn, 8)

    local function setState(state)
        on = state
        btn.Text = on and "ON" or "OFF"
        btn.BackgroundColor3 = on and ACCENT or BTN_OFF
        btn.TextColor3 = on and ACCENT_TEXT or DIM
        callback(on)
    end

    btn.MouseButton1Click:Connect(function()
        setState(not on)
    end)

    return {
        set = setState,
        get = function() return on end
    }
end

local function makeInput(name, default, callback)
    order += 1
    local row = Instance.new("Frame")
    row.LayoutOrder = order
    row.Size = UDim2.new(1, 0, 0, 42)
    row.BackgroundColor3 = CARD
    row.BorderSizePixel = 0
    row.Parent = content
    corner(row, 10)
    stroke(row)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(0.55, 0, 1, 0)
    lbl.Position = UDim2.fromOffset(14, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = name
    lbl.TextColor3 = TEXT
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextSize = 13
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = row

    local box = Instance.new("TextBox")
    box.Size = UDim2.fromOffset(80, 28)
    box.Position = UDim2.new(1, -94, 0.5, -14)
    box.BackgroundColor3 = Color3.fromRGB(12, 35, 22)
    box.Text = tostring(default)
    box.TextColor3 = TEXT
    box.Font = Enum.Font.GothamMedium
    box.TextSize = 13
    box.ClearTextOnFocus = false
    box.Parent = row
    corner(box, 8)
    stroke(box, BORDER)

    box.FocusLost:Connect(function()
        local n = tonumber(box.Text)
        if n then
            callback(n)
            box.Text = tostring(n)
        else
            box.Text = tostring(default)
        end
    end)
end

local function makeKeybind(name, getName)
    order += 1
    local row = Instance.new("Frame")
    row.LayoutOrder = order
    row.Size = UDim2.new(1, 0, 0, 42)
    row.BackgroundColor3 = CARD
    row.BorderSizePixel = 0
    row.Parent = content
    corner(row, 10)
    stroke(row)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(0.5, 0, 1, 0)
    lbl.Position = UDim2.fromOffset(14, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = name
    lbl.TextColor3 = TEXT
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextSize = 13
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = row

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.fromOffset(90, 28)
    btn.Position = UDim2.new(1, -104, 0.5, -14)
    btn.BackgroundColor3 = Color3.fromRGB(12, 35, 22)
    btn.Text = getName()
    btn.TextColor3 = GOLD
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 12
    btn.AutoButtonColor = false
    btn.Parent = row
    corner(btn, 8)
    stroke(btn, BORDER)

    return btn
end

-- ==================== BUILD UI =================
makeSection("🎁 HANDS PULL")

pullToggleBtn = makeToggle("Pull Vector", true, function(v)
    PULL_ENABLED = v
end)

local pullHoldBtn = makeKeybind("Hold Key", function()
    if PullHoldKey.Kind == "Mouse" then
        return PullHoldKey.Code == Enum.UserInputType.MouseButton1 and "M1" or "M2"
    end
    return tostring(PullHoldKey.Code):gsub("Enum.KeyCode.", "")
end)

local pullToggleKeyBtn = makeKeybind("Toggle Key", function()
    return tostring(PullToggleKey.Code):gsub("Enum.KeyCode.", "")
end)

makeInput("Smoothness", magnetSmoothness, function(v)
    magnetSmoothness = math.clamp(v, MIN_SMOOTHNESS, MAX_SMOOTHNESS)
end)

makeInput("Radius", pullRadius, function(v)
    pullRadius = math.clamp(v, MIN_RADIUS, MAX_RADIUS)
end)

makeInput("Strength", burstStrength, function(v)
    burstStrength = math.clamp(v, MIN_BURST, MAX_BURST)
end)

makeSection("🦌 SPEED")

walkToggleBtn = makeToggle("WalkSpeed", true, function(v)
    WALK_SPEED_ENABLED = v
    if humanoid then
        humanoid.WalkSpeed = v and CUSTOM_WALKSPEED or DEFAULT_WALKSPEED
    end
end)

local walkKeyBtn = makeKeybind("Toggle Key", function()
    return tostring(WalkSpeedToggleKey.Code):gsub("Enum.KeyCode.", "")
end)

makeInput("Speed Value", CUSTOM_WALKSPEED, function(v)
    CUSTOM_WALKSPEED = v
    if humanoid and WALK_SPEED_ENABLED then
        humanoid.WalkSpeed = v
    end
end)

makeSection("⚡ CFRAME SPEED")

cfSpeedToggleBtn = makeToggle("CFrame Speed", false, function(v)
    CF_SPEED_ENABLED = v
end)

local cfSpeedKeyBtn = makeKeybind("Toggle Key", function()
    if CfSpeedToggleKey.Kind == "Mouse" then
        return CfSpeedToggleKey.Code == Enum.UserInputType.MouseButton1 and "M1" or "M2"
    end
    local name = tostring(CfSpeedToggleKey.Code):gsub("Enum.KeyCode.", "")
    if name == "ButtonR3" then return "R3" end
    return name
end)

makeInput("Speed Boost", CF_SPEED_BOOST, function(v)
    CF_SPEED_BOOST = math.clamp(v, 0, 100)
end)

makeSection("❄️ COMBAT")

hitboxToggleBtn = makeToggle("Hitbox Expand", true, function(v)
    HITBOX_ENABLED = v
    if not v then resetHitboxes() end
end)

makeInput("Hitbox Size", HITBOX_SIZE, function(v)
    HITBOX_SIZE = math.clamp(v, 1, 15)
end)

trToggleBtn = makeToggle("Tackle Reach", true, function(v)
    TR_ENABLED = v
end)

makeInput("TR Size", TR_SIZE, function(v)
    TR_SIZE = math.clamp(v, 1, 20)
end)

makeSection("⛄ ROUND HITBOX")

roundHitboxToggleBtn = makeToggle("Round Hitbox", true, function(v)
    ROUND_HITBOX_ENABLED = v
    if v and character then
        createRoundHitbox(character)
    else
        destroyRoundHitbox()
    end
end)

makeInput("Round Size", ROUND_HITBOX_SIZE, function(v)
    ROUND_HITBOX_SIZE = math.clamp(v, 2, 20)
    updateRoundHitbox()
end)

makeSection("🔔 AUTO STICKY")

stickyToggleBtn = makeToggle("Auto Sticky", false, function(v)
    AUTO_STICKY_ENABLED = v
end)

makeInput("Balance Radius", balanceRadius, function(v)
    balanceRadius = math.clamp(v, 2, 15)
end)

makeInput("Correction Speed", correctionSpeed, function(v)
    correctionSpeed = math.clamp(v, 0.5, 15)
end)

makeInput("Boost Power", BOOST_POWER, function(v)
    BOOST_POWER = math.clamp(v, 0, 200)
end)

makeInput("Y Offset", yOffset, function(v)
    yOffset = math.clamp(v, -5, 15)
end)

makeInput("Vertical Min", verticalRangeMin, function(v)
    verticalRangeMin = math.clamp(v, -10, 5)
end)

makeInput("Vertical Max", verticalRangeMax, function(v)
    verticalRangeMax = math.clamp(v, 0, 15)
end)

makeSection("🧤 OG CATCH")

ogCatchToggleBtn = makeToggle("OG Catch", false, function(v)
    OG_CATCH_ENABLED = v
    if v then
        ogCatchStart()
        if character then ogCatchBindCharacter(character) end
    else
        ogCatchStop()
    end
end)

makeInput("Grip Angle", OG_CATCH_ANGLE, function(v)
    OG_CATCH_ANGLE = math.clamp(v, 0, 180)
end)

makeSection("🚀 AUTO BOOST")

autoBoostToggleBtn = makeToggle("Auto Boost", false, function(v)
    AUTO_BOOST_ENABLED = v
    if v and character then
        autoBoostSetupChar(character)
    elseif not v then
        autoBoostClearConnections()
    end
end)

local autoBoostKeyBtn = makeKeybind("Toggle Key", function()
    if AutoBoostToggleKey.Kind == "Mouse" then
        return AutoBoostToggleKey.Code == Enum.UserInputType.MouseButton1 and "M1" or "M2"
    end
    local name = tostring(AutoBoostToggleKey.Code):gsub("Enum.KeyCode.", "")
    if name == "ButtonR1" then return "RB" end
    if name == "ButtonL1" then return "LB" end
    if name == "ButtonR2" then return "R2" end
    if name == "ButtonL2" then return "L2" end
    return name
end)

makeInput("Boost Force", AUTO_BOOST_FORCE, function(v)
    AUTO_BOOST_FORCE = math.clamp(v, 30, 300)
end)

makeSection("🛡️ ANTI BALL PHASE")

antiBallPhaseToggleBtn = makeToggle("Anti Ball Phase", false, function(v)
    ANTI_BALL_PHASE_ENABLED = v
    if v then antiBallPhaseStart() else antiBallPhaseStop() end
end)

makeInput("Detection Radius", ABP_DETECTION_RADIUS, function(v)
    ABP_DETECTION_RADIUS = math.clamp(v, 5, 200)
end)

makeInput("Drop Height", ABP_DROP_HEIGHT, function(v)
    ABP_DROP_HEIGHT = math.clamp(v, 1, 50)
end)

makeInput("Check Interval", ABP_DETECTION_INTERVAL, function(v)
    ABP_DETECTION_INTERVAL = math.clamp(v, 0.05, 5)
end)

makeSection("🌀 AUTO SIDE-TECH")

autoSideTechToggleBtn = makeToggle("Auto Side-Tech", false, function(v)
    AUTO_SIDE_TECH_ENABLED = v
    if not v then astClearSide() end
end)

local autoSideTechKeyBtn = makeKeybind("Toggle Key", function()
    if AutoSideTechToggleKey.Kind == "Mouse" then
        return AutoSideTechToggleKey.Code == Enum.UserInputType.MouseButton1 and "M1" or "M2"
    end
    local name = tostring(AutoSideTechToggleKey.Code):gsub("Enum.KeyCode.", "")
    if name == "ButtonR1" then return "RB" end
    if name == "ButtonL1" then return "LB" end
    if name == "ButtonR2" then return "R2" end
    if name == "ButtonL2" then return "L2" end
    return name
end)

makeInput("Snap Range", AST_DETECT_RANGE, function(v)
    AST_DETECT_RANGE = math.clamp(v, 1, 100)
end)

makeInput("Side Angle", AST_SIDE_ANGLE, function(v)
    AST_SIDE_ANGLE = math.clamp(v, -180, 180)
end)

makeSection("🏈 BALL TP")

ballTpToggleBtn = makeToggle("Ball TP", false, function(v)
    BALL_TP_ENABLED = v
    if v then
        ballTpStartHitboxHooks()
    end
end)

makeInput("Reach", BALL_TP_REACH, function(v)
    BALL_TP_REACH = math.clamp(v, 1, 100)
end)

makeSection("🎯 EXTENDED REACH")

extReachToggleBtn = makeToggle("Extended Reach", false, function(v)
    EXT_REACH_ENABLED = v
end)

makeInput("Reach Distance", EXT_REACH_DISTANCE, function(v)
    EXT_REACH_DISTANCE = math.clamp(v, 10, 500)
end)

makeInput("Aggression", EXT_REACH_AGGRESSION, function(v)
    EXT_REACH_AGGRESSION = math.clamp(v, 1, 10)
end)

makeInput("Prediction Frames", EXT_REACH_PREDICTION_FRAMES, function(v)
    EXT_REACH_PREDICTION_FRAMES = math.clamp(v, 1, 30)
end)

makeSection("⚡ PREPACKET LATENCY")

prepacketToggleBtn = makeToggle("Prepacket Latency", false, function(v)
    PREPACKET_ENABLED = v
end)

makeInput("Throw Detect Speed", PREPACKET_THROW_DETECT_SPEED, function(v)
    PREPACKET_THROW_DETECT_SPEED = math.clamp(v, 5, 200)
end)

makeInput("Interval", PREPACKET_INTERVAL, function(v)
    PREPACKET_INTERVAL = math.clamp(v, 0.02, 1)
end)

-------------------------------------------------
-- KEYBIND SYSTEM
-------------------------------------------------
local waitingFor = nil

local function getKeyName(bind)
    if bind.Kind == "Mouse" then
        if bind.Code == Enum.UserInputType.MouseButton1 then return "M1" end
        if bind.Code == Enum.UserInputType.MouseButton2 then return "M2" end
        return "Mouse"
    end
    local name = tostring(bind.Code):gsub("Enum.KeyCode.", "")
    if name == "ButtonR2" then return "R2" end
    if name == "ButtonL2" then return "L2" end
    if name == "ButtonL1" then return "LB" end
    if name == "ButtonR1" then return "RB" end
    if name == "ButtonR3" then return "R3" end
    return name
end

pullHoldBtn.MouseButton1Click:Connect(function()
    waitingFor = "hold"
    pullHoldBtn.Text = "..."
end)

pullToggleKeyBtn.MouseButton1Click:Connect(function()
    waitingFor = "pullToggle"
    pullToggleKeyBtn.Text = "..."
end)

walkKeyBtn.MouseButton1Click:Connect(function()
    waitingFor = "walkToggle"
    walkKeyBtn.Text = "..."
end)

autoBoostKeyBtn.MouseButton1Click:Connect(function()
    waitingFor = "autoBoostToggle"
    autoBoostKeyBtn.Text = "..."
end)

autoSideTechKeyBtn.MouseButton1Click:Connect(function()
    waitingFor = "autoSideTechToggle"
    autoSideTechKeyBtn.Text = "..."
end)

cfSpeedKeyBtn.MouseButton1Click:Connect(function()
    waitingFor = "cfSpeedToggle"
    cfSpeedKeyBtn.Text = "..."
end)

local function matches(input, bind)
    if bind.Kind == "Mouse" then
        return input.UserInputType == bind.Code
    end
    return input.KeyCode == bind.Code
end

-------------------------------------------------
-- DRAG
-------------------------------------------------
local dragging, dragStart, startPos
header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = panel.Position
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        panel.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)

-------------------------------------------------
-- INPUT
-------------------------------------------------
UserInputService.InputBegan:Connect(function(input, gp)
    if waitingFor then
        local bind
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.MouseButton2
        or input.UserInputType == Enum.UserInputType.MouseButton3 then
            bind = {Kind = "Mouse", Code = input.UserInputType}
        elseif input.KeyCode ~= Enum.KeyCode.Unknown and input.KeyCode ~= Enum.KeyCode.Escape then
            bind = {Kind = "Key", Code = input.KeyCode}
        end
        if bind then
            if waitingFor == "hold" then
                PullHoldKey = bind
                pullHoldBtn.Text = getKeyName(bind)
            elseif waitingFor == "pullToggle" then
                PullToggleKey = bind
                pullToggleKeyBtn.Text = getKeyName(bind)
            elseif waitingFor == "walkToggle" then
                WalkSpeedToggleKey = bind
                walkKeyBtn.Text = getKeyName(bind)
            elseif waitingFor == "autoBoostToggle" then
                AutoBoostToggleKey = bind
                autoBoostKeyBtn.Text = getKeyName(bind)
            elseif waitingFor == "autoSideTechToggle" then
                AutoSideTechToggleKey = bind
                autoSideTechKeyBtn.Text = getKeyName(bind)
            elseif waitingFor == "cfSpeedToggle" then
                CfSpeedToggleKey = bind
                cfSpeedKeyBtn.Text = getKeyName(bind)
            end
        end
        waitingFor = nil
        return
    end

    if gp then return end

    if input.KeyCode == Enum.KeyCode.RightShift then
        mainGui.Enabled = not mainGui.Enabled
        return
    end

    if matches(input, PullHoldKey) or input.KeyCode == Enum.KeyCode.ButtonR2 then
        isPulling = true
    end

    if matches(input, PullToggleKey) then
        PULL_ENABLED = not PULL_ENABLED
        pullToggleBtn.set(PULL_ENABLED)
    end

    if matches(input, WalkSpeedToggleKey) then
        WALK_SPEED_ENABLED = not WALK_SPEED_ENABLED
        walkToggleBtn.set(WALK_SPEED_ENABLED)
        if humanoid then
            humanoid.WalkSpeed = WALK_SPEED_ENABLED and CUSTOM_WALKSPEED or DEFAULT_WALKSPEED
        end
    end

    if matches(input, CfSpeedToggleKey) then
        CF_SPEED_ENABLED = not CF_SPEED_ENABLED
        cfSpeedToggleBtn.set(CF_SPEED_ENABLED)
    end

    if matches(input, AutoBoostToggleKey) then
        AUTO_BOOST_ENABLED = not AUTO_BOOST_ENABLED
        autoBoostToggleBtn.set(AUTO_BOOST_ENABLED)
        if AUTO_BOOST_ENABLED then
            if character then autoBoostSetupChar(character) end
        else
            autoBoostClearConnections()
        end
    end

    if matches(input, AutoSideTechToggleKey) then
        AUTO_SIDE_TECH_ENABLED = not AUTO_SIDE_TECH_ENABLED
        autoSideTechToggleBtn.set(AUTO_SIDE_TECH_ENABLED)
        if not AUTO_SIDE_TECH_ENABLED then astClearSide() end
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if matches(input, PullHoldKey) or input.KeyCode == Enum.KeyCode.ButtonR2 then
        isPulling = false
        updateAccumulator = 0
    end
end)

print("Zern Hub (Solara / Delta / Xeno compatible) loaded")
end

-- KEY LOGIN GUI (matches the Zern Hub green / red / gold theme)
pcall(function()
    local oldLogin = PlayerGui:FindFirstChild("ZernKeyLogin")
    if oldLogin then oldLogin:Destroy() end
end)

local LoginGui = Instance.new("ScreenGui")
LoginGui.Name = "ZernKeyLogin"
LoginGui.ResetOnSpawn = false
LoginGui.IgnoreGuiInset = true
LoginGui.Parent = PlayerGui

local BG = Color3.fromRGB(10, 30, 18)
local CARD = Color3.fromRGB(18, 45, 28)
local RED = Color3.fromRGB(220, 30, 40)
local GOLD = Color3.fromRGB(255, 200, 60)
local TEXT = Color3.fromRGB(240, 245, 240)
local DIM = Color3.fromRGB(150, 175, 155)
local BORDER = Color3.fromRGB(60, 110, 70)

local function addCorner(obj, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius or 10)
    c.Parent = obj
end

local function addStroke(obj, color, thickness)
    local s = Instance.new("UIStroke")
    s.Color = color or BORDER
    s.Thickness = thickness or 1
    s.Parent = obj
end

local panel = Instance.new("Frame")
panel.Name = "LoginPanel"
panel.Size = UDim2.fromOffset(330, 225)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.BackgroundColor3 = BG
panel.BorderSizePixel = 0
panel.Parent = LoginGui
addCorner(panel, 14)
addStroke(panel, GOLD, 1.5)

local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, 52)
header.BackgroundColor3 = Color3.fromRGB(140, 20, 30)
header.BorderSizePixel = 0
header.Parent = panel
addCorner(header, 14)

local stripe = Instance.new("Frame")
stripe.Size = UDim2.new(1, 0, 0, 3)
stripe.Position = UDim2.new(0, 0, 1, -3)
stripe.BackgroundColor3 = GOLD
stripe.BorderSizePixel = 0
stripe.Parent = header

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -24, 1, 0)
title.Position = UDim2.fromOffset(14, 0)
title.BackgroundTransparency = 1
title.Text = "🎄 ZERN HUB KEY 🎄"
title.TextColor3 = GOLD
title.Font = Enum.Font.GothamBlack
title.TextSize = 18
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = header

local prompt = Instance.new("TextLabel")
prompt.Size = UDim2.new(1, -32, 0, 24)
prompt.Position = UDim2.fromOffset(16, 68)
prompt.BackgroundTransparency = 1
prompt.Text = "Enter your access key to continue"
prompt.TextColor3 = TEXT
prompt.Font = Enum.Font.GothamMedium
prompt.TextSize = 13
prompt.Parent = panel

local keyBox = Instance.new("TextBox")
keyBox.Name = "KeyInput"
keyBox.Size = UDim2.new(1, -32, 0, 40)
keyBox.Position = UDim2.fromOffset(16, 101)
keyBox.BackgroundColor3 = CARD
keyBox.BorderSizePixel = 0
keyBox.Text = ""
keyBox.PlaceholderText = "Enter key..."
keyBox.PlaceholderColor3 = DIM
keyBox.TextColor3 = TEXT
keyBox.Font = Enum.Font.Gotham
keyBox.TextSize = 14
keyBox.ClearTextOnFocus = false
keyBox.TextXAlignment = Enum.TextXAlignment.Center
keyBox.Parent = panel
addCorner(keyBox, 9)
addStroke(keyBox, BORDER)

local enter = Instance.new("TextButton")
enter.Name = "EnterButton"
enter.Size = UDim2.new(1, -32, 0, 38)
enter.Position = UDim2.fromOffset(16, 151)
enter.BackgroundColor3 = RED
enter.BorderSizePixel = 0
enter.Text = "UNLOCK HUB"
enter.TextColor3 = Color3.fromRGB(255, 255, 255)
enter.Font = Enum.Font.GothamBold
enter.TextSize = 13
enter.AutoButtonColor = true
enter.Parent = panel
addCorner(enter, 9)

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -32, 0, 20)
status.Position = UDim2.fromOffset(16, 192)
status.BackgroundTransparency = 1
status.Text = ""
status.TextColor3 = DIM
status.Font = Enum.Font.Gotham
status.TextSize = 11
status.Parent = panel

local checking = false
local function checkKey()
    if checking then return end
    if keyBox.Text == "zernjumps91" then
        checking = true
        status.Text = "ACCESS GRANTED!"
        status.TextColor3 = GOLD
        enter.Text = "LOADING..."
        task.wait(0.35)
        LoginGui:Destroy()
        StartZernHub()
    else
        status.Text = "Wrong key. Try again."
        status.TextColor3 = RED
        keyBox.Text = ""
    end
end

enter.MouseButton1Click:Connect(checkKey)
keyBox.FocusLost:Connect(function(enterPressed)
    if enterPressed then checkKey() end
end)
