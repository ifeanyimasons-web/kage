-- PixelIcons (ModuleScript, ReplicatedStorage)
-- Pixel art drawn with small UI frames, so nothing has to be uploaded.
-- Each letter in Rows is one pixel, colored by Palette. "." is see-through.
-- Change a letter to change a pixel.

local PixelIcons = {}

PixelIcons.Icons = {
	Shinobi = {
		Palette = {
			["#"] = Color3.fromHex("14121a"),
			["s"] = Color3.fromHex("ffd9b8"),
			["S"] = Color3.fromHex("e0a884"),
			["e"] = Color3.fromHex("1c1a26"),
			["w"] = Color3.fromHex("ffffff"),
			["h"] = Color3.fromHex("f0c04a"),
			["H"] = Color3.fromHex("ffe48a"),
			["d"] = Color3.fromHex("b9822a"),
			["b"] = Color3.fromHex("2c5fb8"),
			["B"] = Color3.fromHex("4a86e0"),
			["m"] = Color3.fromHex("aab4c4"),
			["M"] = Color3.fromHex("e2e8f2"),
			["r"] = Color3.fromHex("ff9c8c"),
			["o"] = Color3.fromHex("2f6fd0"),
			["O"] = Color3.fromHex("5b98f0"),
			["c"] = Color3.fromHex("1f3f7a"),
			["z"] = Color3.fromHex("dfe6f2"),
		},
		Rows = {
			"..........................",
			"............##............",
			".......#...#hh#...........",
			"......#h#..#hh#..#........",
			"....#.#hh##hhhh##h#..#....",
			"...#h##hhhhhhhhhhhh##h#...",
			"...#hh#hhhhhHHhhhhh#hh#...",
			"..#.#hhhhhHHhhHHhhhhh#.#..",
			".#h##hhhhHhhhhhhHhhhh##h#.",
			".#hhhhhhHhhhhhhhhHhhhhhh#.",
			"..#hhhhhhhhhddhhhhhhhhh#..",
			"...#hhhhdhhdhhdhhdhhhh#...",
			"..#hhhdhddhddddhddhdhhh#..",
			".#hhbbbbmmmmmmmmmmbbbbhh#.",
			"..#hbBBBmMMMMMMMMmBBBbh#..",
			"...#bbbbmmmmmmmmmmbbbb#...",
			"...#hdSSSSSSSSSSSSSSdh#...",
			"...#hsssessssssssesssh#...",
			"....#sssessssssssesss#....",
			"....#srrssssssswssrrs#....",
			".....#ssssswwwwsssss#.....",
			".....##SSssssssssSS##.....",
			"....#ooooSSSSSSSSoooo#....",
			"...#oOoooccccccccoooOo#...",
			"...#oOooooccooccooooOo#...",
			"...#oOoooooozzooooooOo#...",
		},
	},
	Akatsuki = {
		Palette = {
			["#"] = Color3.fromHex("14121a"),
			["s"] = Color3.fromHex("ffd9b8"),
			["S"] = Color3.fromHex("e0a884"),
			["e"] = Color3.fromHex("1c1a26"),
			["w"] = Color3.fromHex("ffffff"),
			["h"] = Color3.fromHex("e8742a"),
			["H"] = Color3.fromHex("ffa050"),
			["d"] = Color3.fromHex("a8481a"),
			["k"] = Color3.fromHex("22202c"),
			["K"] = Color3.fromHex("3c3a4c"),
			["r"] = Color3.fromHex("d02c3c"),
		},
		Rows = {
			"..........................",
			"..........................",
			"..........#...............",
			"........##h#..##.#........",
			"......##h#hh##hh#h##......",
			".....#h#hhhhhhhhhh#h#.....",
			"....##hhhhHHhhHHhhhh##....",
			"...#h#hhhHHhhhhHHhhh#h#...",
			"...#hhhhHhhhhhhhhHhhhh#...",
			"....#hhhhhhhhhhhhhhhh#....",
			"...#hhhhhhhhhhhhhhhhhh#...",
			"..#hhhhhdhhdhhdhhdhhhhh#..",
			"...#hhdhhdhhddhhdhhdhh#...",
			"...#hhdhdsdhddhdsdhdhh#...",
			"...#hdSSdSSdSSdSSdSSdh#...",
			"...#hsssssssssssssSssh#...",
			"....#ssddddssssddddss#....",
			"....#sseeesssssseeess#....",
			"....#sssssssssssssSss#....",
			"...#rkssssssSSsssSsskr#...",
			"..#rrkksssssssssssskkrr#..",
			"..#kkrkkSSSSSSSSSSkkrkk#..",
			"..#kkkrkkSSkkkkSSkkrkkk#..",
			".#kKkkkrrkkkrrkkkrrkkkKk#.",
			".#kKkkkkkrrrrrrrrkkkkkKk#.",
			".#kKkkkkkkkkrrkkkkkkkkKk#.",
		},
	},
}

-- Draws rows of letters into parent, on a grid of gridWidth x gridHeight pixels.
-- offsetX / offsetY move the drawing inside that grid.
-- overlap: extra screen pixels on every frame, hides gaps between them (1 if left out)
function PixelIcons.DrawRows(rows, palette, parent, gridWidth, gridHeight, offsetX, offsetY, overlap)
	offsetX = offsetX or 0
	offsetY = offsetY or 0
	overlap = overlap or 1
	local open = {} -- blocks that may still grow down: "first-last" -> { Letter, First, Last, Top, Bottom }
	local done = {}
	for y, row in rows do
		local still = {}
		local x = 1
		while x <= #row do
			local letter = row:sub(x, x)
			local last = x
			while last < #row and row:sub(last + 1, last + 1) == letter do
				last += 1
			end
			if palette[letter] then
				-- Same color and same width as right above: make that block taller instead of adding one
				local key = x .. "-" .. last
				local block = open[key]
				if block and block.Letter == letter then
					block.Bottom = y
				else
					block = { Letter = letter, First = x, Last = last, Top = y, Bottom = y }
					table.insert(done, block)
				end
				still[key] = block
			end
			x = last + 1
		end
		open = still
	end
	for _, block in done do
		local pixel = Instance.new("Frame")
		pixel.BorderSizePixel = 0
		pixel.BackgroundColor3 = palette[block.Letter]
		pixel.Position = UDim2.fromScale((offsetX + block.First - 1) / gridWidth, (offsetY + block.Top - 1) / gridHeight)
		pixel.Size = UDim2.new(
			(block.Last - block.First + 1) / gridWidth,
			overlap,
			(block.Bottom - block.Top + 1) / gridHeight,
			overlap
		)
		pixel.Parent = parent
	end
end

-- Draws the icon inside parent, filling it. Returns false if there's no icon with that name.
function PixelIcons.Draw(name, parent)
	local icon = PixelIcons.Icons[name]
	if not icon then
		return false
	end
	PixelIcons.DrawRows(icon.Rows, icon.Palette, parent, #icon.Rows[1], #icon.Rows)
	return true
end

return PixelIcons
