-- UIKit (ModuleScript, StarterPlayerScripts)
-- Small helpers and colors shared by the menu scripts.

local TweenService = game:GetService("TweenService")

local UIKit = {}

UIKit.UI_FONT = Enum.Font.GothamBold
UIKit.BODY_FONT = Enum.Font.Gotham

UIKit.DARK = Color3.fromRGB(14, 12, 16)
UIKit.PANEL = Color3.fromRGB(28, 24, 30)
UIKit.ORANGE = Color3.fromRGB(255, 130, 30)
UIKit.WHITE = Color3.new(1, 1, 1)
UIKit.GREY = Color3.fromRGB(160, 160, 165)
UIKit.BUTTON_GREY = Color3.fromRGB(60, 56, 64)
UIKit.GREEN = Color3.fromRGB(60, 170, 90)
UIKit.RED = Color3.fromRGB(255, 90, 90)

function UIKit.make(className, props, children)
	local instance = Instance.new(className)
	local parent = nil
	for k, v in props or {} do
		if k == "Parent" then
			parent = v
		else
			instance[k] = v
		end
	end
	for _, child in children or {} do
		child.Parent = instance
	end
	if parent then
		instance.Parent = parent -- last, so everything is ready when it appears
	end
	return instance
end
local make = UIKit.make

function UIKit.corner(radius)
	return make("UICorner", { CornerRadius = UDim.new(0, radius or 10) })
end

function UIKit.stroke(color, thickness)
	return make("UIStroke", {
		Color = color or UIKit.WHITE,
		Thickness = thickness or 2,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

function UIKit.label(props)
	local base = {
		BackgroundTransparency = 1,
		TextColor3 = UIKit.WHITE,
		Font = UIKit.UI_FONT,
		TextScaled = true,
	}
	for k, v in props do
		base[k] = v
	end
	return make("TextLabel", base)
end

function UIKit.button(text, color, props)
	local base = {
		Text = text,
		BackgroundColor3 = color or UIKit.ORANGE,
		TextColor3 = UIKit.WHITE,
		Font = UIKit.UI_FONT,
		TextScaled = true,
		AutoButtonColor = true,
	}
	for k, v in props or {} do
		base[k] = v
	end
	return make("TextButton", base, {
		UIKit.corner(8),
		make("UITextSizeConstraint", { MaxTextSize = 26 }),
		make("UIPadding", {
			PaddingTop = UDim.new(0.18, 0),
			PaddingBottom = UDim.new(0.18, 0),
			PaddingLeft = UDim.new(0, 8),
			PaddingRight = UDim.new(0, 8),
		}),
	})
end

function UIKit.tween(instance, time, goal, style)
	local t = TweenService:Create(
		instance,
		TweenInfo.new(time, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		goal
	)
	t:Play()
	return t
end

return UIKit
