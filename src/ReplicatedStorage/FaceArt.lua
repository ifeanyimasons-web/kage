-- FaceArt (ModuleScript, ReplicatedStorage)
-- Pixel art eyes, noses, mouths and marks. The face is 24 x 24 pixels.
-- Eyes and marks are the LEFT half of the face (12 wide) and get mirrored.
-- Letters: k dark line, w white, i eye color, d dark eye color, h eyebrow (hair color),
--          n skin shadow, m darker skin shadow, r red, "." see-through

local PixelIcons = require(script.Parent:WaitForChild("PixelIcons"))

local FaceArt = {}

local GRID = 24

FaceArt.Eyes = {
	{ Name = "Calm", Rows = {
		"...hhhhhh...",
		"............",
		"...kkkkkk...",
		"...wwidww...",
		"...wwiiww...",
		"....nnnn....",
	} },
	{ Name = "Bright", Rows = {
		"....hhhhh...",
		"....kkkkk...",
		"...kwwidwk..",
		"...wwidddw..",
		"...wwiiiww..",
		"....wiiiw...",
		".....nnn....",
	} },
	{ Name = "Narrow", Rows = {
		"...hhhhhh...",
		"............",
		"............",
		"..kkkkkkkk..",
		"....widw....",
		"....nnnn....",
	} },
	{ Name = "Tired", Rows = {
		"...hhhhh....",
		"........h...",
		"...nnnnnn...",
		"..kkkkkkk...",
		"...wiidww...",
		"...mmmmmm...",
		"....nnnn....",
	} },
	{ Name = "Fierce", Rows = {
		"..hhh.......",
		"...hhhhhh...",
		"..kk..hhhh..",
		"...kkkkkk...",
		"....widwkk..",
		".....wiw....",
		"......nn....",
	} },
	{ Name = "Cold", Rows = {
		"............",
		"...hhhhhhh..",
		"..kkkkkkkk..",
		"...wwidww...",
		"....wiiw....",
		"...kkkkk....",
	} },
	{ Name = "Naruto", Rows = {
		"...hhhhh....",
		".......hh...",
		"...kkkkkk...",
		"..kwwidwk...",
		"...wiidiw...",
		"...wwiiiw...",
		"....kkkk....",
	} },
	{ Name = "Sasuke", Rows = {
		"...hhhh.....",
		".....hhhhh..",
		"..kkkk......",
		"...kkkkkkk..",
		"....widdw...",
		"....wiiww...",
		"...nkkkk....",
	} },
	{ Name = "Lashed", Rows = {
		"....hhhhh...",
		".k..........",
		".kkkkkkkk...",
		"..kkwidwwk..",
		".k.wwidiw...",
		"...wwiiiw...",
		"....nnnn....",
	} },
	{ Name = "Gentle", Rows = {
		".....hhhh...",
		"...hh.......",
		"....kkkk....",
		"...kwidwk...",
		"..kwwiiww...",
		"...wwiiww...",
		"....nnnn....",
	} },
	{ Name = "Cat", Rows = {
		"..hhhh......",
		"......hhh...",
		".kk.kkkk....",
		"..kkwwdwk...",
		"...wiidiwk..",
		"....wiiwk...",
		".....kkk....",
	} },
}

FaceArt.Noses = {
	{ Name = "Pointed", Rows = { "..m...", ".m....", "mm....", ".nmm.." } },
	{ Name = "Triangle", Rows = { "...n..", "..nn..", ".nnm..", "nnmm.." } },
	{ Name = "Bridge", Rows = { "..m...", "..m...", "..m...", ".mmmm." } },
	{ Name = "Dot", Rows = { "......", "......", ".m..m.", "......" } },
	{ Name = "Button", Rows = { "......", "..nn..", ".nnnn.", ".m..m." } },
	{ Name = "Hook", Rows = { "...m..", "...m..", "...m..", ".mmm.." } },
	{ Name = "Check", Rows = { "....m.", "...m..", ".mm...", "..m..." } },
	{ Name = "Line", Rows = { "......", "..mm..", "..mm..", "......" } },
}

FaceArt.Mouths = {
	{ Name = "Neutral", Rows = { "............", "...kkkkkk...", "............", "....nnnn....", "............" } },
	{ Name = "Smile", Rows = { "..k......k..", "...k....k...", "....kkkk....", "............", "............" } },
	{ Name = "Smirk", Rows = { ".........k..", "........kk..", "...kkkkk....", "....nnn.....", "............" } },
	{ Name = "Frown", Rows = { "............", "....kkkk....", "...k....k...", "..k......k..", "............" } },
	{ Name = "Sasuke", Rows = { "............", "...kkkkk....", "........k...", "....nnn.....", "............" } },
	{ Name = "Naruto", Rows = { ".kkkkkkkkkk.", ".kwwwwwwwwk.", "..kwwwwwwk..", "...krrrrk...", "....kkkk...." } },
	{ Name = "Serious", Rows = { "............", "....kkkk....", "............", ".....nn.....", "............" } },
	{ Name = "Fang", Rows = { "............", "..kkkkkkkk..", "...w....w...", "....nnnn....", "............" } },
}

FaceArt.Marks = {
	{ Name = "None", Rows = {} },
	{ Name = "Whiskers", Rows = {
		".kkkk.......",
		"............",
		"kkkkk.......",
		"............",
		".kkkk.......",
	} },
}

-- Where each piece sits on the 24 x 24 face (column, row from the top left)
local PLACE = {
	Eyes = { X = 0, Y = 9 },
	Noses = { X = 9, Y = 14 },
	Mouths = { X = 6, Y = 18 },
	Marks = { X = 0, Y = 15 },
}

local function find(list, name)
	for _, entry in list do
		if entry.Name == name then
			return entry
		end
	end
	return nil
end

local function mirrored(rows)
	local out = {}
	for i, row in rows do
		out[i] = row .. row:reverse()
	end
	return out
end

-- The pixels of one piece, ready to draw
function FaceArt.GetRows(kind, name)
	local entry = find(FaceArt[kind], name)
	if not entry then
		return {}
	end
	if kind == "Eyes" or kind == "Marks" then
		return mirrored(entry.Rows)
	end
	return entry.Rows
end

function FaceArt.Palette(skin, hair, eye)
	local dark = Color3.fromRGB(26, 20, 28)
	return {
		k = dark,
		w = Color3.fromRGB(250, 250, 252),
		i = eye,
		d = eye:Lerp(Color3.new(0, 0, 0), 0.65),
		h = hair:Lerp(dark, 0.35),
		n = skin:Lerp(Color3.fromRGB(110, 40, 30), 0.22),
		m = skin:Lerp(Color3.fromRGB(70, 20, 20), 0.45),
		r = Color3.fromRGB(196, 60, 66),
	}
end

-- Draws a whole face into a square frame or SurfaceGui
function FaceArt.DrawFace(look, palette, parent)
	for _, piece in {
		{ "Marks", look.Mark },
		{ "Noses", look.Nose },
		{ "Mouths", look.Mouth },
		{ "Eyes", look.Eyes },
	} do
		local place = PLACE[piece[1]]
		PixelIcons.DrawRows(FaceArt.GetRows(piece[1], piece[2]), palette, parent, GRID, GRID, place.X, place.Y)
	end
end

return FaceArt
