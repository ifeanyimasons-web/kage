-- SimpleAnimate (ModuleScript, ReplicatedStorage)
-- Idle, run, jump and fall for an R6 character with no Animate script (enemies).
-- Uses Roblox's own R6 animations.

local SimpleAnimate = {}

local IDS = {
	Idle = "rbxassetid://180435571",
	Run = "rbxassetid://180426354",
	Jump = "rbxassetid://125750702",
	Fall = "rbxassetid://180436148",
}

function SimpleAnimate.Start(character)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = humanoid
	end
	local tracks = {}
	for name, id in IDS do
		local animation = Instance.new("Animation")
		animation.AnimationId = id
		local ok, track = pcall(animator.LoadAnimation, animator, animation)
		if not ok then
			return
		end
		track.Priority = name == "Idle" and Enum.AnimationPriority.Idle or Enum.AnimationPriority.Movement
		track.Looped = name ~= "Jump"
		tracks[name] = track
	end
	local current
	local function play(name)
		if current == name then
			return
		end
		if current then
			tracks[current]:Stop(0.15)
		end
		current = name
		tracks[name]:Play(0.15)
	end
	humanoid.Running:Connect(function(speed)
		if speed > 0.75 then
			play("Run")
			tracks.Run:AdjustSpeed(speed / 14.5)
		else
			play("Idle")
		end
	end)
	humanoid.Jumping:Connect(function(active)
		if active then
			play("Jump")
		end
	end)
	humanoid.FreeFalling:Connect(function(active)
		if active then
			play("Fall")
		end
	end)
	humanoid.Died:Connect(function()
		for _, track in tracks do
			track:Stop(0)
		end
	end)
	play("Idle")
end

return SimpleAnimate
