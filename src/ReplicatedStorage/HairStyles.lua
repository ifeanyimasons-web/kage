-- HairStyles (ModuleScript, ReplicatedStorage)
-- Every hairstyle, built out of sharp locks, blocks and round pieces around a 1.2 stud head.
-- In here: +Y is up, -Z is the front of the face, +X is the character's right.

local HairStyles = {}

local V = Vector3.new

---------------------------------------------------------------------
-- SHAPES
---------------------------------------------------------------------
local function newBuilder()
	local h = { Pieces = {} }
	local bangs = 0

	-- shade: below 0 darker, above 0 lighter
	local function add(kind, size, cframe, shade, color)
		table.insert(h.Pieces, { Kind = kind, Size = size, CFrame = cframe, Shade = shade or 0, Color = color })
	end

	function h.box(x, y, z, sx, sy, sz, rx, ry, rz, shade, color)
		local rotation = CFrame.Angles(math.rad(rx or 0), math.rad(ry or 0), math.rad(rz or 0))
		add("Block", V(sx, sy, sz), CFrame.new(x, y, z) * rotation, shade, color)
	end

	-- A squashed ball
	function h.dome(x, y, z, sx, sy, sz, shade)
		add("Dome", V(sx, sy, sz), CFrame.new(x, y, z), shade)
	end

	function h.ball(x, y, z, size, shade)
		add("Ball", V(size, size, size), CFrame.new(x, y, z), shade)
	end

	-- Standing or lying rod with round sides (used for soft corners)
	function h.rod(x, y, z, length, size, upright, shade)
		add("Cylinder", V(length, size, size), CFrame.new(x, y, z) * CFrame.Angles(0, 0, upright and math.pi / 2 or 0), shade)
	end

	-- A sharp lock of hair that gets thinner on every side until it ends in a point.
	-- Starts at from, points along dir. facing: which way the wide side looks (outward if left out).
	-- flat: only the outer half, for locks that lie against the head.
	function h.spike(from, dir, width, length, thick, shade, facing, flat)
		dir = dir.Unit
		facing = facing or V(from.X, 0, from.Z)
		local side = facing:Cross(dir)
		if side.Magnitude < 0.2 then
			side = V(0, 0, -1):Cross(dir)
			if side.Magnitude < 0.2 then
				side = V(1, 0, 0)
			end
		end
		side = side.Unit
		local out = dir:Cross(side).Unit
		local frame = CFrame.fromMatrix(from, out, dir, side)
		thick = thick or width * 0.7
		local a, b = flat and thick or thick / 2, width / 2
		for turn = flat and 1 or 0, flat and 2 or 3 do
			local sx, sz = a, b
			if turn % 2 == 1 then
				sx, sz = b, a
			end
			local cframe = frame * CFrame.Angles(0, turn * math.pi / 2, 0) * CFrame.new(-sx / 2, length / 2, sz / 2)
			-- The two halves get slightly different tones, so there's a fold down the middle
			add("Corner", V(sx, length, sz), cframe, (shade or 0) + (turn < 2 and 0.035 or -0.035))
		end
	end

	-- A spike that bends: a second lock grows out of the middle and points along bend
	function h.curve(from, dir, bend, width, length, thick, shade, facing, flat)
		h.spike(from, dir, width, length, thick, shade, facing, flat)
		h.spike(from + dir.Unit * length * 0.3, bend, width * 0.78, length * 0.85, (thick or width * 0.7) * 0.8, (shade or 0) + 0.05, facing, flat)
	end

	-- A block with a round top and round corners. front / back are z positions.
	function h.soft(half, front, back, bottom, top, r, shade)
		local xs, flat = { -(half - r), half - r }, half - r
		local zs = { front + r, back - r }
		local low, tall = (top - r + bottom) / 2, math.max(top - r - bottom, 0.02)
		local midZ, deep = (front + back) / 2, back - front
		h.box(0, low, midZ, half * 2, tall, deep - r * 2, 0, 0, 0, shade)
		h.box(0, low, midZ, flat * 2, tall, deep, 0, 0, 0, shade)
		h.box(0, (top + bottom) / 2, midZ, flat * 2, top - bottom, deep - r * 2, 0, 0, 0, shade)
		for _, z in zs do
			h.rod(0, top - r, z, flat * 2, r * 2, false, shade)
			for _, x in xs do
				h.rod(x, low, z, tall, r * 2, true, shade)
				h.ball(x, top - r, z, r * 2, shade)
			end
		end
		for _, x in xs do
			add("Cylinder", V(deep - r * 2, r * 2, r * 2), CFrame.new(x, top - r, midZ) * CFrame.Angles(0, math.pi / 2, 0), shade)
		end
	end

	-- A lock at the hairline: a long point hanging down and a short one leaning back over the head.
	-- lean: how far it goes sideways. tall: how far the top sticks up (flat and smooth if left out)
	function h.bang(x, length, width, lean, shade, tall)
		bangs += 1
		local uneven = bangs * 3 % 7 -- tiny differences keep the locks apart
		local thick = 0.17 + uneven * 0.01
		local start = V(x, 0.54 + uneven * 0.012, -0.55)
		local down = V(lean, -1, -0.12 / length).Unit
		h.spike(start, down, width, length, thick, shade, V(0, 0, -1), true)
		h.spike(start, -down, width, tall and tall + uneven * 0.02 or 0.2, thick, (shade or 0) + 0.05, V(0, 0, -1), true)
	end

	-- Hair covering the skull, with round corners. side / back: how low it goes
	-- (0.6 = top of head, -0.6 = chin)
	function h.cap(side, back, sideFront, thickness)
		local t = thickness or 0.12
		local half = 0.6 + t
		local r = 0.16 -- how round the corners are
		h.soft(half, -0.62, half, 0.4, half, r)
		-- Back of the head
		h.box(0, (0.6 + back) / 2, 0.6 + t / 2 - 0.05, (half - r) * 2, 0.6 - back, t + 0.1, 0, 0, 0, -0.06)
		for _, x in { -1, 1 } do
			h.rod(x * (half - r), (0.6 + back) / 2, half - r, 0.6 - back, r * 2, true, -0.05)
		end
		-- Sides
		local front = sideFront or -0.3
		local rear = half - r
		for _, x in { -1, 1 } do
			h.box(x * (0.6 + t / 2 - 0.04), (0.6 + side) / 2, (rear + front) / 2, t + 0.08, 0.6 - side, rear - front, 0, 0, 0, -0.04)
			-- The edge by the ears ends in points instead of a straight line
			h.spike(V(x * 0.6, side + 0.02, front + 0.13), V(0, -1, -0.12), 0.26, 0.3, t, 0, V(x, 0, 0), true)
			h.spike(V(x * 0.6, side + 0.02, front + 0.36), V(0, -1, -0.05), 0.28, 0.2, t, -0.04, V(x, 0, 0), true)
		end
	end

	-- Locks hanging over the forehead: { x, length, width, lean }
	-- ruffled: also adds short spikes standing up along the hairline
	function h.fringe(list, ruffled)
		for i, lock in list do
			local x, length, width, lean = lock[1], lock[2], lock[3] or 0.34, lock[4] or 0
			h.bang(x * 0.95, length + 0.04, width * 1.15, lean, i % 2 == 0 and 0.06 or 0, ruffled and 0.32)
			-- A thin strand next to it
			local away = lean < 0 and 1 or -1
			h.bang(x * 0.95 + width * 0.4 * away, length * 0.72, width * 0.6, lean * 0.4 + away * 0.12, -0.06)
			if ruffled then
				-- Short hair sticks up at the front
				local tall = i % 2 == 0 and 0.42 or 0.32
				h.spike(V(x * 0.9, 0.55, -0.5), V(x * 0.5 + lean * 0.8, 1, -0.75), width * 1.1, tall, 0.26, i % 2 == 0 and 0.02 or 0.07, V(0, 0, -1))
			end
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
	local up = V(0, 1, 0)
	h.curve(V(0, 0.6, 0), V(0.1, 1, 0.1), V(-0.3, 1, 0.1), 0.62, length * 1.15, 0.6, 0.06)
	h.curve(V(0, 0.55, -0.38), V(-0.1, 1, -0.6), V(0.3, 1, -0.2), 0.6, length * 0.95, 0.5, 0.05)
	h.curve(V(0, 0.5, 0.45), V(0, lift, 1), V(0, lift + 0.6, 1), 0.7, length * 1.1, 0.6, -0.04)
	h.spike(V(0, 0.15, 0.55), V(0, lift - 0.5, 1), 0.8, length, 0.55, -0.1, up)
	for _, s in { -1, 1 } do
		h.curve(V(s * 0.32, 0.55, -0.2), V(s * 0.55, 1, -0.25), V(s * 0.2, 1, -0.1), 0.6, length * 1.1, 0.55, 0.02)
		h.curve(V(s * 0.32, 0.55, 0.3), V(s * 0.6, 1, 0.6), V(s * 0.3, 1, 0.8), 0.62, length * 1.1, 0.55, 0.04)
		h.curve(V(s * 0.48, 0.42, -0.05), V(s, lift, -0.15), V(s, lift + 0.7, 0), 0.55, length * 1.05, 0.5, -0.03, up)
		h.spike(V(s * 0.48, 0.32, 0.3), V(s, lift - 0.15, 0.4), 0.6, length, 0.5, 0.03, up)
		h.spike(V(s * 0.48, 0.08, 0.35), V(s, lift - 0.6, 0.6), 0.6, length * 0.9, 0.5, -0.08, up)
	end
end

-- Hair down the back in layered locks
local function mane(h, bottom, width, wild)
	local locks = 5
	local step = width / locks
	for i = 1, locks do
		local x = (i - (locks + 1) / 2) * step
		local tip = i % 2 == 0 and 0.28 or 0
		local tone = i % 2 == 0 and -0.05 or 0.03
		local low = bottom + 0.25
		h.box(x, (0.5 + low) / 2, 0.72, step + 0.03, 0.5 - low, 0.2, 0, 0, 0, tone)
		h.spike(V(x, low + 0.02, 0.72), V(x * (wild and 0.7 or 0.12), -1, wild and 0.35 or 0), step * 1.35, 0.6 + tip, 0.26, tone, V(0, 0, 1))
		-- Shorter locks on top, so it isn't one flat sheet
		local start = i % 2 == 0 and 0.35 or 0.05
		h.spike(V(x + step * 0.3, start, 0.8), V(x * 0.25, -1, wild and 0.3 or 0.04), step * 1.3, math.min(1.1, (start - bottom) * 0.8), 0.14, tone + 0.06, V(0, 0, 1), true)
	end
end

-- Two face-framing locks
local function sideLocks(h, length, x, width)
	width = width or 0.32
	x = x or 0.52
	for _, s in { -1, 1 } do
		h.bang(s * x, length, width * 1.1, s * 0.08, 0.03)
		h.spike(V(s * (x + 0.08), 0.5, -0.46), V(s * 0.06, -1, -0.03), width * 1.1, length * 0.8, 0.24, -0.05, V(0, 0, -1), true)
	end
end

local function centerPart(h, length)
	for _, s in { 1, -1 } do
		h.bang(s * 0.14, length, 0.42, s * 0.6, 0.04)
		h.bang(s * 0.36, length + 0.14, 0.36, s * 0.32, -0.03)
	end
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
		h.fringe({ { -0.45, 0.42, 0.36, -0.2 }, { -0.15, 0.36, 0.36, -0.1 }, { 0.15, 0.36, 0.36, 0.1 }, { 0.45, 0.42, 0.36, 0.2 } }, true)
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
		h.fringe({ { -0.3, 0.5, 0.34, -0.25 }, { 0, 0.4, 0.34, 0.1 }, { 0.3, 0.5, 0.34, 0.25 } }, true)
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
		h.fringe({ { -0.4, 0.45, 0.36, -0.5 }, { -0.05, 0.32, 0.36, -0.5 }, { 0.35, 0.3, 0.36, -0.4 } }, true)
	end },
	{ "Obito", function(h)
		h.cap(0, -0.2)
		bush(h, 0.36, 0.45)
		h.fringe({ { -0.48, 0.34, 0.3 }, { -0.24, 0.26, 0.3 }, { 0, 0.34, 0.3 }, { 0.24, 0.26, 0.3 }, { 0.48, 0.34, 0.3 } }, true)
	end },
	{ "Spiky", function(h)
		h.cap(0.15, -0.1)
		h.spike(V(0, 0.62, 0), V(0, 1, 0), 0.55, 0.95, 0.5, 0.06)
		h.spike(V(0, 0.6, -0.42), V(0, 1, -0.3), 0.5, 0.75, 0.4, 0.03)
		h.spike(V(0, 0.6, 0.42), V(0, 1, 0.45), 0.55, 0.75, 0.4, -0.05)
		h.pair(V(0.32, 0.6, -0.3), V(0.3, 1, -0.2), 0.48, 0.8, 0.4)
		h.pair(V(0.36, 0.6, 0.15), V(0.45, 1, 0.15), 0.5, 0.85, 0.4, 0.04)
		h.pair(V(0.52, 0.5, -0.05), V(0.9, 0.9, 0), 0.45, 0.55, 0.35, -0.05)
		h.fringe({ { -0.4, 0.28, 0.34 }, { -0.12, 0.22, 0.3 }, { 0.14, 0.28, 0.3 }, { 0.42, 0.22, 0.34 } }, true)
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
		sideLocks(h, 1.7, 0.64, 0.26)
	end },
	{ "Tobirama", function(h)
		h.cap(-0.05, -0.2)
		h.spike(V(0, 0.6, -0.35), V(0.1, 1, 0.15), 0.6, 0.6, 0.45, 0.05)
		h.pair(V(0.3, 0.6, -0.3), V(0.25, 1, 0.25), 0.5, 0.55, 0.4)
		h.pair(V(0.35, 0.58, 0.15), V(0.4, 0.9, 0.6), 0.55, 0.65, 0.4, 0.04)
		h.spike(V(0, 0.55, 0.4), V(0, 0.7, 1), 0.65, 0.65, 0.45, -0.04)
		h.pair(V(0.6, 0.25, -0.05), V(0.55, 0.3, 1), 0.4, 0.6, 0.25, -0.05)
		h.fringe({ { -0.5, 0.3, 0.26, -0.1 }, { 0.5, 0.3, 0.26, 0.1 }, { 0.1, 0.22, 0.3, 0.2 } }, true)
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
		h.fringe({ { -0.46, 0.3, 0.32, -0.2 }, { -0.16, 0.22, 0.32, -0.2 }, { 0.16, 0.22, 0.32, 0.2 }, { 0.46, 0.3, 0.32, 0.2 } }, true)
	end },
	{ "Gaara", function(h)
		h.cap(-0.05, -0.25)
		bush(h, 0.3, 0.25)
		h.fringe({ { -0.48, 0.5, 0.3, 0.1 }, { -0.22, 0.34, 0.32, 0.3 }, { 0.12, 0.26, 0.34, 0.4 }, { 0.48, 0.45, 0.28, 0.05 } }, true)
	end },
	{ "Rock Lee", function(h)
		-- A shiny bowl cut
		h.soft(0.76, -0.76, 0.76, 0.24, 0.84, 0.3)
		h.soft(0.72, -0.3, 0.72, -0.2, 0.5, 0.24, -0.06)
		h.box(-0.26, 0.6, -0.752, 0.3, 0.07, 0.03, 0, 0, 0, 0.5) -- shine
		h.box(0.02, 0.6, -0.752, 0.1, 0.07, 0.03, 0, 0, 0, 0.5)
	end },
	{ "Deidara", function(h)
		h.cap(-0.45, -0.5, -0.3)
		mane(h, -1.2, 1.3)
		h.box(0, 0.8, 0.4, 0.3, 0.3, 0.3, 0, 0, 0, -0.35)
		h.ball(0, 0.92, 0.58, 0.44, 0.03)
		h.spike(V(0, 0.9, 0.45), V(0, 0.45, 1), 0.5, 0.6, 0.35, 0.05)
		h.spike(V(0, 0.9, 0.6), V(0, -0.7, 0.9), 0.5, 0.9, 0.35)
		h.fringe({ { -0.35, 1.35, 0.6, -0.08 }, { 0.1, 0.45, 0.4, 0.4 }, { 0.55, 0.8, 0.26, 0.05 } })
	end },
	{ "Sasori", function(h)
		h.cap(-0.1, -0.3)
		bush(h, 0.34, 0.15)
		h.fringe({ { -0.5, 0.6, 0.3, 0.12 }, { -0.26, 0.42, 0.32, 0.2 }, { 0.02, 0.46, 0.32, -0.12 }, { 0.28, 0.4, 0.32, -0.2 }, { 0.52, 0.58, 0.28, -0.05 } }, true)
	end },
	{ "Jiraiya", function(h)
		h.cap(-0.3, -0.4)
		bush(h, 0.55, 0.5)
		mane(h, -1.9, 1.5, true)
		h.pair(V(0.5, -0.5, 0.75), V(0.8, -1, 0.3), 0.55, 0.9, 0.35)
		sideLocks(h, 1.6, 0.62, 0.28)
		h.fringe({ { -0.3, 0.32, 0.36, -0.3 }, { 0, 0.26, 0.34 }, { 0.3, 0.32, 0.36, 0.3 } }, true)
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
		h.fringe({ { -0.4, 0.34, 0.34, 0.35 }, { -0.1, 0.3, 0.34, -0.3 }, { 0.2, 0.36, 0.34, 0.3 }, { 0.48, 0.32, 0.3, -0.2 } }, true)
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
		h.fringe({ { -0.4, 0.42, 0.36 }, { -0.13, 0.4, 0.34 }, { 0.13, 0.42, 0.34 }, { 0.4, 0.4, 0.36 } })
		sideLocks(h, 1.7, 0.56, 0.3)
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
		h.ball(0, 0.93, 0.68, 0.5, 0.04)
		h.spike(V(0, 0.95, 0.68), V(0, -1, 0.14), 0.55, 2.7, 0.35, 0.03, V(0, 0, 1))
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
		h.fringe({ { -0.42, 0.45, 0.36, -0.25 }, { -0.05, 0.36, 0.38, -0.2 }, { 0.35, 0.45, 0.38, 0.25 } }, true)
	end },
	{ "Konan", function(h)
		h.cap(-0.5, -0.55, -0.45)
		h.fringe({ { -0.36, 0.44, 0.38, 0.1 }, { -0.06, 0.38, 0.36, 0.12 }, { 0.24, 0.42, 0.36, 0.1 }, { 0.44, 0.5, 0.3 } })
		sideLocks(h, 1.35, 0.56, 0.28)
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
		h.bang(-0.56, 1.3, 0.3, -0.05)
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

-- The pieces of a hairstyle: { Kind (Block, Corner, Ball, Dome, Cylinder), Size, CFrame (from the middle of the head), Shade, Color? }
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
