-- HairStyles (ModuleScript, ReplicatedStorage)
-- Every hairstyle, built out of blocks, wedges and balls around a 1.2 stud head.
-- In here: +Y is up, -Z is the front of the face, +X is the character's right.

local HairStyles = {}

local V = Vector3.new

---------------------------------------------------------------------
-- SHAPES
---------------------------------------------------------------------
local function newBuilder()
	local h = { Pieces = {} }

	-- shade: below 0 darker, above 0 lighter
	local function add(kind, size, cframe, shade, color)
		table.insert(h.Pieces, { Kind = kind, Size = size, CFrame = cframe, Shade = shade or 0, Color = color })
	end

	function h.box(x, y, z, sx, sy, sz, rx, ry, rz, shade, color)
		local rotation = CFrame.Angles(math.rad(rx or 0), math.rad(ry or 0), math.rad(rz or 0))
		add("Block", V(sx, sy, sz), CFrame.new(x, y, z) * rotation, shade, color)
	end

	function h.ball(x, y, z, size, shade)
		add("Ball", V(size, size, size), CFrame.new(x, y, z), shade)
	end

	-- A pointy lock of hair: starts at from, points along dir. Made of two wedges.
	-- facing: which way the flat side looks (outward from the head if left out)
	function h.spike(from, dir, width, length, thick, shade, facing)
		dir = dir.Unit
		facing = facing or V(from.X, 0, from.Z)
		local side = dir:Cross(facing)
		if side.Magnitude < 0.2 then
			side = dir:Cross(V(0, 1, 0))
			if side.Magnitude < 0.2 then
				side = V(1, 0, 0)
			end
		end
		side = side.Unit
		local flat = dir:Cross(side).Unit
		local frame = CFrame.fromMatrix(from, flat, dir, side)
		local size = V(thick or width * 0.7, length, width / 2)
		add("Wedge", size, frame * CFrame.new(0, length / 2, -width / 4), shade)
		add("Wedge", size, frame * CFrame.new(0, length / 2, width / 4) * CFrame.Angles(0, math.pi, 0), shade)
	end

	-- Hair covering the skull. side / back: how low it goes (0.6 = top of head, -0.6 = chin)
	function h.cap(side, back, sideFront, thickness)
		local t = thickness or 0.12
		local w = 1.2 + t * 2
		h.box(0, 0.6 + t * 0.4, 0.02, w, t * 1.1, w - 0.04)
		h.box(0, 0.6 + t * 1.35, 0.03, w * 0.86, t, w * 0.86, 0, 0, 0, 0.03)
		h.box(0, (0.6 + back) / 2, 0.6 + t / 2, w, 0.6 - back, t, 0, 0, 0, -0.08)
		local front = sideFront or -0.3
		for _, x in { -1, 1 } do
			h.box(x * (0.6 + t / 2), (0.6 + side) / 2, (0.6 + front) / 2, t, 0.6 - side, 0.6 - front, 0, 0, 0, -0.05)
		end
	end

	-- Locks hanging over the forehead: { x, length, width, lean }
	function h.fringe(list, y, z)
		for i, lock in list do
			h.spike(
				V(lock[1], y or 0.7, z or -0.67),
				V(lock[4] or 0, -1, 0),
				lock[3] or 0.34,
				lock[2],
				0.14,
				i % 2 == 0 and 0.06 or 0,
				V(0, 0, -1)
			)
		end
	end

	-- Two mirrored spikes
	function h.pair(from, dir, width, length, thick, shade)
		h.spike(from, dir, width, length, thick, shade)
		h.spike(V(-from.X, from.Y, from.Z), V(-dir.X, dir.Y, dir.Z), width, length, thick, shade)
	end

	return h
end

---------------------------------------------------------------------
-- SHARED PIECES
---------------------------------------------------------------------
-- Bushy spikes going out in every direction
local function bush(h, length, lift)
	h.spike(V(0, 0.62, 0), V(0, 1, 0.1), 0.6, length * 1.05, 0.5, 0.08)
	h.spike(V(0, 0.6, -0.4), V(0, 1, -0.55), 0.55, length * 0.85, 0.4, 0.04)
	h.spike(V(0, 0.55, 0.45), V(0, lift, 1), 0.6, length, 0.45, -0.05)
	h.spike(V(0, 0.2, 0.55), V(0, lift - 0.5, 1), 0.7, length * 0.9, 0.45, -0.1)
	h.pair(V(0.35, 0.6, -0.15), V(0.6, 1, -0.2), 0.55, length, 0.45)
	h.pair(V(0.35, 0.58, 0.35), V(0.6, 1, 0.6), 0.55, length, 0.45, 0.05)
	h.pair(V(0.55, 0.42, 0.05), V(1, lift, 0), 0.5, length * 0.95, 0.4, -0.04)
	h.pair(V(0.55, 0.2, 0.4), V(1, lift - 0.35, 0.6), 0.5, length * 0.85, 0.4, -0.08)
end

-- Hair down the back in straight locks
local function mane(h, bottom, width, wild)
	local locks = 5
	for i = 1, locks do
		local x = (i - (locks + 1) / 2) * (width / locks)
		local y = 0.55
		local tip = wild and (i % 2 == 0 and 0.25 or 0) or 0
		h.box(x, (y + bottom) / 2, 0.74, width / locks + 0.02, y - bottom, 0.24, 0, 0, 0, i % 2 == 0 and -0.04 or 0.03)
		h.spike(V(x, bottom + 0.02, 0.74), V(x * (wild and 0.7 or 0.15), -1, wild and 0.35 or 0), width / locks + 0.06, 0.35 + tip, 0.24, 0, V(0, 0, 1))
	end
end

-- Two face-framing locks
local function sideLocks(h, length, x, width)
	for _, s in { -1, 1 } do
		h.spike(V(s * (x or 0.52), 0.62, -0.68), V(s * 0.06, -1, 0), width or 0.32, length, 0.16, 0.04, V(0, 0, -1))
	end
end

local function centerPart(h, length)
	h.spike(V(0.08, 0.68, -0.66), V(0.55, -1, 0), 0.4, length, 0.14, 0.05, V(0, 0, -1))
	h.spike(V(-0.08, 0.68, -0.66), V(-0.55, -1, 0), 0.4, length, 0.14, 0, V(0, 0, -1))
end

local function tail(h, from, dir, length, width, shade)
	h.box(from.X, from.Y, from.Z, 0.26, 0.26, 0.2, 0, 0, 0, -0.35)
	h.spike(from, dir, width, length, width * 0.7, shade, V(0, 0, 1))
end

---------------------------------------------------------------------
-- MALE
---------------------------------------------------------------------
local male = {
	{ "Naruto", function(h)
		h.cap(0.05, -0.2)
		bush(h, 0.62, 0.55)
		h.fringe({ { -0.45, 0.42, 0.36, -0.2 }, { -0.15, 0.36, 0.36, -0.1 }, { 0.15, 0.36, 0.36, 0.1 }, { 0.45, 0.42, 0.36, 0.2 } })
	end },
	{ "Sasuke", function(h)
		h.cap(-0.15, -0.35)
		h.spike(V(0, 0.55, 0.4), V(0, 0.9, 1), 0.7, 0.75, 0.5, 0.04)
		h.spike(V(0, 0.2, 0.6), V(0, 0.45, 1), 0.7, 0.7, 0.5, -0.05)
		h.pair(V(0.35, 0.5, 0.45), V(0.45, 0.8, 1), 0.55, 0.72, 0.45)
		h.pair(V(0.38, 0.1, 0.55), V(0.5, 0.3, 1), 0.55, 0.6, 0.4, -0.08)
		sideLocks(h, 1.05, 0.46, 0.42)
		h.fringe({ { -0.2, 0.42, 0.34, -0.35 }, { 0.2, 0.42, 0.34, 0.35 } })
	end },
	{ "Bald", function() end },
	{ "Minato", function(h)
		h.cap(-0.05, -0.3)
		bush(h, 0.55, 0.35)
		sideLocks(h, 1.15, 0.56, 0.34)
		h.fringe({ { -0.3, 0.5, 0.34, -0.25 }, { 0, 0.4, 0.34, 0.1 }, { 0.3, 0.5, 0.34, 0.25 } })
	end },
	{ "Buzz Cut", function(h)
		h.cap(0.1, 0, -0.4, 0.05)
		h.box(0, 0.5, -0.62, 1.24, 0.2, 0.05, 0, 0, 0, -0.06)
	end },
	{ "Locs", function(h)
		h.cap(0.1, 0)
		for i = 0, 6 do
			local x = -0.6 + i * 0.2
			h.box(x, -0.2, 0.74, 0.15, 1.5 - (i % 2) * 0.18, 0.15, 4, 0, 0, i % 2 == 0 and 0.06 or -0.05)
		end
		for _, s in { -1, 1 } do
			for i = 0, 3 do
				h.box(s * 0.75, 0.05 + (i % 2) * 0.06, -0.38 + i * 0.27, 0.15, 1.05, 0.16, 0, 0, s * 5, i % 2 == 0 and 0.05 or -0.04)
			end
		end
		for i = 0, 4 do
			local x = -0.52 + i * 0.26
			h.box(x, 0.52 - math.abs(x) * 0.25, -0.7, 0.16, 0.45 + math.abs(x) * 0.5, 0.15, 0, 0, x * 14, i % 2 == 0 and 0.06 or 0)
		end
	end },
	{ "Madara", function(h)
		h.cap(-0.4, -0.5, -0.45)
		mane(h, -1.5, 1.7, true)
		h.pair(V(0.55, 0.1, 0.5), V(0.9, -0.5, 0.6), 0.6, 0.7, 0.4)
		h.pair(V(0.6, -0.4, 0.65), V(0.8, -0.8, 0.4), 0.6, 0.8, 0.35, -0.05)
		h.pair(V(0.4, 0.6, 0.3), V(0.7, 0.5, 0.8), 0.6, 0.6, 0.4, 0.05)
		h.fringe({ { 0.42, 1.1, 0.42, 0.05 }, { 0.12, 0.85, 0.42, 0.15 }, { -0.5, 1.15, 0.34, -0.06 }, { -0.2, 0.4, 0.34, -0.5 } })
	end },
	{ "Kakashi", function(h)
		h.cap(-0.05, -0.25)
		-- Everything leans to one side
		h.spike(V(-0.1, 0.6, -0.35), V(-0.45, 1, -0.25), 0.6, 0.85, 0.45, 0.06)
		h.spike(V(0.1, 0.6, 0), V(-0.35, 1, 0.1), 0.7, 1.05, 0.5, 0.03)
		h.spike(V(-0.35, 0.55, 0.05), V(-0.9, 1, 0), 0.6, 0.85, 0.45, -0.03)
		h.spike(V(0.4, 0.6, 0.1), V(0.15, 1, 0.1), 0.55, 0.75, 0.45, 0.05)
		h.spike(V(0, 0.55, 0.45), V(-0.3, 0.9, 0.7), 0.7, 0.85, 0.45, -0.05)
		h.spike(V(-0.55, 0.3, 0.2), V(-1, 0.35, 0.2), 0.5, 0.5, 0.35, -0.06)
		h.fringe({ { -0.4, 0.45, 0.36, -0.5 }, { -0.05, 0.32, 0.36, -0.5 }, { 0.35, 0.3, 0.36, -0.4 } })
	end },
	{ "Obito", function(h)
		h.cap(0, -0.2)
		bush(h, 0.36, 0.45)
		h.fringe({ { -0.48, 0.34, 0.3 }, { -0.24, 0.26, 0.3 }, { 0, 0.34, 0.3 }, { 0.24, 0.26, 0.3 }, { 0.48, 0.34, 0.3 } })
	end },
	{ "Spiky", function(h)
		h.cap(0.15, -0.1)
		h.spike(V(0, 0.62, 0), V(0, 1, 0), 0.55, 0.95, 0.5, 0.06)
		h.spike(V(0, 0.6, -0.42), V(0, 1, -0.3), 0.5, 0.75, 0.4, 0.03)
		h.spike(V(0, 0.6, 0.42), V(0, 1, 0.45), 0.55, 0.75, 0.4, -0.05)
		h.pair(V(0.32, 0.6, -0.3), V(0.3, 1, -0.2), 0.48, 0.8, 0.4)
		h.pair(V(0.36, 0.6, 0.15), V(0.45, 1, 0.15), 0.5, 0.85, 0.4, 0.04)
		h.pair(V(0.52, 0.5, -0.05), V(0.9, 0.9, 0), 0.45, 0.55, 0.35, -0.05)
		h.fringe({ { -0.4, 0.28, 0.34 }, { -0.12, 0.22, 0.3 }, { 0.14, 0.28, 0.3 }, { 0.42, 0.22, 0.34 } })
	end },
	{ "Curly", function(h)
		h.cap(0, -0.2)
		for i = 0, 7 do
			local a = i / 8 * math.pi * 2
			h.ball(math.cos(a) * 0.5, 0.78, math.sin(a) * 0.5, 0.5, i % 2 == 0 and 0.06 or -0.04)
		end
		h.ball(0, 0.92, 0, 0.6, 0.04)
		for i = 0, 9 do
			local a = i / 10 * math.pi * 2
			h.ball(math.cos(a) * 0.66, 0.48, math.sin(a) * 0.66, 0.44, i % 2 == 0 and -0.04 or 0.05)
		end
		for i = 0, 6 do
			local a = i / 6 * math.pi
			h.ball(math.cos(a) * 0.68, 0.1, math.sin(a) * 0.5 + 0.2, 0.42, i % 2 == 0 and 0.03 or -0.07)
		end
	end },
	{ "Long", function(h)
		h.cap(-0.5, -0.5, -0.4)
		mane(h, -1.1, 1.4)
		sideLocks(h, 1.35, 0.56, 0.34)
		h.fringe({ { -0.35, 0.5, 0.36, -0.25 }, { -0.05, 0.42, 0.36, -0.15 }, { 0.28, 0.5, 0.36, 0.15 } })
	end },
	{ "Hashirama", function(h)
		h.cap(-0.55, -0.55, -0.55)
		mane(h, -1.7, 1.45)
		centerPart(h, 0.6)
		h.box(0.62, 0.05, -0.62, 0.2, 1.15, 0.14)
		h.box(-0.62, 0.05, -0.62, 0.2, 1.15, 0.14)
		sideLocks(h, 1.7, 0.64, 0.26)
	end },
	{ "Tobirama", function(h)
		h.cap(-0.05, -0.2)
		h.spike(V(0, 0.6, -0.35), V(0.1, 1, 0.15), 0.6, 0.6, 0.45, 0.05)
		h.pair(V(0.3, 0.6, -0.3), V(0.25, 1, 0.25), 0.5, 0.55, 0.4)
		h.pair(V(0.35, 0.58, 0.15), V(0.4, 0.9, 0.6), 0.55, 0.65, 0.4, 0.04)
		h.spike(V(0, 0.55, 0.4), V(0, 0.7, 1), 0.65, 0.65, 0.45, -0.04)
		h.pair(V(0.6, 0.25, -0.05), V(0.55, 0.3, 1), 0.4, 0.6, 0.25, -0.05)
		h.fringe({ { -0.5, 0.3, 0.26, -0.1 }, { 0.5, 0.3, 0.26, 0.1 }, { 0.1, 0.22, 0.3, 0.2 } })
	end },
	{ "Itachi", function(h)
		h.cap(-0.35, -0.5, -0.35)
		centerPart(h, 0.5)
		sideLocks(h, 1.4, 0.5, 0.36)
		tail(h, V(0, -0.45, 0.78), V(0, -1, 0.05), 1.3, 0.36)
	end },
	{ "Neji", function(h)
		h.cap(-0.5, -0.55, -0.4)
		mane(h, -1.15, 1.1)
		tail(h, V(0, -1.4, 0.8), V(0, -1, 0), 0.6, 0.5)
		centerPart(h, 0.5)
		sideLocks(h, 1.3, 0.58, 0.28)
	end },
	{ "Shikamaru", function(h)
		h.cap(0.05, -0.1, -0.45, 0.06)
		h.box(0, 0.55, -0.62, 1.24, 0.18, 0.06, 0, 0, 0, -0.05)
		h.box(0, 0.78, 0.4, 0.3, 0.24, 0.3, 0, 0, 0, -0.35)
		h.spike(V(0, 0.85, 0.42), V(0, 1, 0.5), 0.55, 0.75, 0.4, 0.05)
		h.pair(V(0.08, 0.85, 0.42), V(0.7, 1, 0.35), 0.45, 0.7, 0.35)
		h.pair(V(0.08, 0.85, 0.45), V(1, 0.4, 0.5), 0.4, 0.55, 0.3, -0.06)
	end },
	{ "Choji", function(h)
		h.cap(-0.4, -0.5, -0.2)
		mane(h, -1.3, 1.9, true)
		h.pair(V(0.6, 0.35, 0.35), V(1, 0.1, 0.5), 0.6, 0.65, 0.45, 0.04)
		h.pair(V(0.62, -0.1, 0.45), V(1, -0.4, 0.5), 0.6, 0.75, 0.45)
		h.pair(V(0.35, 0.62, 0.1), V(0.6, 0.7, 0.7), 0.6, 0.65, 0.45, 0.06)
		h.spike(V(0, 0.62, 0.1), V(0, 0.8, 0.8), 0.65, 0.65, 0.45)
		h.pair(V(0.3, 0.62, -0.45), V(0.4, 0.9, 0.5), 0.5, 0.45, 0.35, 0.03)
		h.fringe({ { -0.46, 0.3, 0.32, -0.2 }, { -0.16, 0.22, 0.32, -0.2 }, { 0.16, 0.22, 0.32, 0.2 }, { 0.46, 0.3, 0.32, 0.2 } })
	end },
	{ "Gaara", function(h)
		h.cap(-0.05, -0.25)
		bush(h, 0.3, 0.25)
		h.fringe({ { -0.48, 0.5, 0.3, 0.1 }, { -0.22, 0.34, 0.32, 0.3 }, { 0.12, 0.26, 0.34, 0.4 }, { 0.48, 0.45, 0.28, 0.05 } })
	end },
	{ "Rock Lee", function(h)
		-- A shiny bowl cut
		h.box(0, 0.5, 0, 1.5, 0.5, 1.5)
		h.box(0, 0.8, 0, 1.3, 0.14, 1.3, 0, 0, 0, 0.05)
		h.box(0, 0.05, 0.67, 1.46, 0.5, 0.14, 0, 0, 0, -0.08)
		h.box(0.67, 0.12, 0.1, 0.14, 0.4, 1.2, 0, 0, 0, -0.05)
		h.box(-0.67, 0.12, 0.1, 0.14, 0.4, 1.2, 0, 0, 0, -0.05)
		h.box(-0.3, 0.62, -0.755, 0.35, 0.08, 0.02, 0, 0, 0, 0.45)
	end },
	{ "Deidara", function(h)
		h.cap(-0.45, -0.5, -0.3)
		mane(h, -1.2, 1.3)
		h.box(0, 0.8, 0.4, 0.3, 0.3, 0.3, 0, 0, 0, -0.35)
		h.spike(V(0, 0.9, 0.45), V(0, 0.45, 1), 0.5, 0.6, 0.35, 0.05)
		h.spike(V(0, 0.9, 0.6), V(0, -0.7, 0.9), 0.5, 0.9, 0.35)
		h.fringe({ { -0.35, 1.35, 0.6, -0.08 }, { 0.1, 0.45, 0.4, 0.4 }, { 0.55, 0.8, 0.26, 0.05 } })
	end },
	{ "Sasori", function(h)
		h.cap(-0.1, -0.3)
		bush(h, 0.34, 0.15)
		h.fringe({ { -0.5, 0.6, 0.3, 0.12 }, { -0.26, 0.42, 0.32, 0.2 }, { 0.02, 0.46, 0.32, -0.12 }, { 0.28, 0.4, 0.32, -0.2 }, { 0.52, 0.58, 0.28, -0.05 } })
	end },
	{ "Jiraiya", function(h)
		h.cap(-0.3, -0.4)
		bush(h, 0.55, 0.5)
		mane(h, -1.9, 1.5, true)
		h.pair(V(0.5, -0.5, 0.75), V(0.8, -1, 0.3), 0.55, 0.9, 0.35)
		sideLocks(h, 1.6, 0.62, 0.28)
		h.fringe({ { -0.3, 0.32, 0.36, -0.3 }, { 0, 0.26, 0.34 }, { 0.3, 0.32, 0.36, 0.3 } })
	end },
	{ "Shisui", function(h)
		h.cap(0, -0.2)
		for i = 0, 8 do
			local a = i / 9 * math.pi * 2
			local x, z = math.cos(a), math.sin(a)
			h.spike(V(x * 0.42, 0.6, z * 0.42), V(x * 1.1, 0.55, z * 1.1), 0.45, 0.42, 0.4, i % 2 == 0 and 0.05 or -0.04)
		end
		h.spike(V(0, 0.62, 0), V(0.3, 1, 0), 0.6, 0.4, 0.5, 0.05)
		h.pair(V(0.58, 0.2, 0.25), V(1, -0.2, 0.4), 0.4, 0.35, 0.35, -0.05)
		h.fringe({ { -0.4, 0.34, 0.34, 0.35 }, { -0.1, 0.3, 0.34, -0.3 }, { 0.2, 0.36, 0.34, 0.3 }, { 0.48, 0.32, 0.3, -0.2 } })
	end },
}

---------------------------------------------------------------------
-- FEMALE
---------------------------------------------------------------------
local female = {
	{ "Tsunade", function(h)
		h.cap(-0.2, -0.45)
		centerPart(h, 0.6)
		sideLocks(h, 1.05, 0.58, 0.28)
		for _, s in { -1, 1 } do
			h.box(s * 0.45, -0.5, 0.72, 0.24, 0.2, 0.24, 0, 0, 0, -0.35)
			h.spike(V(s * 0.45, -0.55, 0.76), V(s * 0.12, -1, 0.05), 0.46, 1.5, 0.3, 0.03, V(0, 0, 1))
		end
	end },
	{ "Sakura", function(h)
		h.cap(-0.55, -0.6, -0.45)
		centerPart(h, 0.55)
		sideLocks(h, 1.15, 0.6, 0.3)
		h.pair(V(0.68, -0.4, 0.2), V(0.5, -1, 0), 0.5, 0.35, 0.16, 0.04)
		h.pair(V(0.4, -0.5, 0.68), V(0.2, -1, 0.35), 0.55, 0.35, 0.16, -0.04)
	end },
	{ "Hinata", function(h)
		h.cap(-0.55, -0.55, -0.45)
		mane(h, -1.7, 1.4)
		h.box(0, 0.46, -0.67, 1.1, 0.36, 0.13, 0, 0, 0, 0.03)
		h.box(0.6, -0.1, -0.64, 0.22, 1.4, 0.15)
		h.box(-0.6, -0.1, -0.64, 0.22, 1.4, 0.15)
	end },
	{ "Tenten", function(h)
		h.cap(0, -0.2)
		h.ball(0.55, 0.92, 0.1, 0.62, 0.04)
		h.ball(-0.55, 0.92, 0.1, 0.62, 0.04)
		h.box(0.48, 0.74, 0.1, 0.36, 0.1, 0.36, 0, 0, -30, -0.4)
		h.box(-0.48, 0.74, 0.1, 0.36, 0.1, 0.36, 0, 0, 30, -0.4)
		h.fringe({ { -0.46, 0.45, 0.32, -0.05 }, { -0.2, 0.36, 0.34, 0.05 }, { 0.1, 0.36, 0.34, -0.05 }, { 0.4, 0.45, 0.34, 0.1 } })
	end },
	{ "Ino", function(h)
		h.cap(-0.1, -0.25, -0.35, 0.08)
		h.box(0, 0.75, 0.55, 0.3, 0.3, 0.26, 0, 0, 0, -0.35)
		h.spike(V(0, 0.95, 0.65), V(0, -1, 0.14), 0.55, 2.7, 0.35, 0.03, V(0, 0, 1))
		h.fringe({ { 0.4, 1.4, 0.5, 0.05 }, { 0, 0.45, 0.42, -0.5 }, { -0.5, 0.6, 0.24, -0.05 } })
	end },
	{ "Kushina", function(h)
		h.cap(-0.55, -0.55, -0.5)
		mane(h, -2.3, 1.55)
		sideLocks(h, 1.6, 0.6, 0.32)
		h.fringe({ { 0.35, 0.55, 0.4, 0.25 }, { 0, 0.5, 0.42, 0.3 }, { -0.3, 0.42, 0.36, -0.3 } })
		h.box(0.42, 0.42, -0.76, 0.2, 0.07, 0.04, 0, 0, -30, 0, Color3.fromRGB(60, 60, 72))
	end },
	{ "Temari", function(h)
		h.cap(-0.1, -0.3)
		for _, s in { -1, 1 } do
			h.box(s * 0.5, 0.7, 0.45, 0.28, 0.28, 0.24, 0, 0, 0, -0.35)
			h.spike(V(s * 0.5, 0.7, 0.45), V(s, 0.75, 0.4), 0.6, 0.8, 0.4, 0.05)
			h.spike(V(s * 0.5, 0.7, 0.45), V(s, 0.15, 0.6), 0.45, 0.6, 0.35, -0.03)
			h.box(s * 0.5, -0.35, 0.6, 0.28, 0.28, 0.24, 0, 0, 0, -0.35)
			h.spike(V(s * 0.5, -0.35, 0.6), V(s, -0.5, 0.5), 0.6, 0.75, 0.4, 0.03)
		end
		h.fringe({ { -0.42, 0.45, 0.36, -0.25 }, { -0.05, 0.36, 0.38, -0.2 }, { 0.35, 0.45, 0.38, 0.25 } })
	end },
	{ "Konan", function(h)
		h.cap(-0.5, -0.55, -0.45)
		h.box(0, 0.46, -0.67, 1.0, 0.3, 0.13, 0, 0, 0, 0.03)
		h.box(0.6, -0.05, -0.64, 0.22, 1.2, 0.15)
		h.box(-0.6, -0.05, -0.64, 0.22, 1.2, 0.15)
		h.ball(0.3, 0.95, 0.35, 0.6, 0.05)
		-- Paper flower
		local paper = Color3.fromRGB(244, 244, 250)
		for i = 0, 2 do
			h.box(0.72, 0.62, 0.1, 0.1, 0.42, 0.16, i * 60, 0, 0, 0, paper)
		end
		h.box(0.77, 0.62, 0.1, 0.08, 0.14, 0.14, 0, 0, 0, 0, Color3.fromRGB(150, 170, 230))
	end },
	{ "Karin", function(h)
		h.cap(-0.55, -0.55, -0.4)
		mane(h, -1.3, 1.4)
		-- Spiky on one side, straight on the other
		h.spike(V(0.62, 0.35, 0.2), V(1, 0.25, 0.2), 0.5, 0.45, 0.35, 0.05)
		h.spike(V(0.64, 0, 0.2), V(1, -0.2, 0.2), 0.5, 0.55, 0.35)
		h.spike(V(0.64, -0.35, 0.25), V(1, -0.6, 0.2), 0.5, 0.6, 0.35, -0.05)
		h.spike(V(0.45, 0.6, 0.2), V(0.7, 0.7, 0.3), 0.5, 0.4, 0.35, 0.05)
		h.box(-0.61, -0.05, -0.64, 0.22, 1.25, 0.15)
		h.fringe({ { -0.35, 0.42, 0.36, -0.1 }, { 0, 0.48, 0.38, 0.2 }, { 0.38, 0.55, 0.38, 0.3 } })
	end },
}

---------------------------------------------------------------------
-- API
---------------------------------------------------------------------
HairStyles.Names = { Male = {}, Female = {} }
local builders = { Male = {}, Female = {} }
for gender, list in { Male = male, Female = female } do
	for _, entry in list do
		table.insert(HairStyles.Names[gender], entry[1])
		builders[gender][entry[1]] = entry[2]
	end
end

function HairStyles.Has(gender, name)
	return builders[gender] ~= nil and builders[gender][name] ~= nil
end

-- The pieces of a hairstyle: { Kind, Size, CFrame (from the middle of the head), Shade, Color? }
function HairStyles.GetPieces(gender, name)
	local build = builders[gender] and builders[gender][name]
	if not build then
		return {}
	end
	local h = newBuilder()
	build(h)
	return h.Pieces
end

return HairStyles
