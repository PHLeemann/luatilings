
Penrose_tilling = Penrose_tilling or {}

local phi, invphi, invphisq = (1+math.sqrt(5))/2, 2/(1+math.sqrt(5)), (2/(1+math.sqrt(5)))^2

-- variables
local iterations = 4
local digits = 4
local scale = 1 -- to scale everything
local homothetyfactor = phi -- homothety factor between two iterations. phi = tiles have constant area, 1 = tiled area is constant


-- creat a new complex number from two real numbers
local function newComplex( r, i )
	return {r=r, i=i}
end

local tenthRoot = {1, 2, 3, 4, 5, 6, 7, 8, 9, 10} -- to store the tenth roots of unity, prepopulated to avoid rehash
for k = 0, 10 do
    tenthRoot[k] = newComplex( math.cos(k * math.pi/5 ), math.sin( k * math.pi/5 ) )
end


-- Store the set of Robinson triangls
local setoftiles = {}
-- each tile is of the form: {n, v1, v2, v3}
-- 1 = counter clockwise gnomon
-- 2 = clockwise gnomon
-- 3 = counter clockwise golden triangle
-- 4 = clockwise golden triangle
-- v1 = the only one with a different angles, then follow the given direction

-- truncat to the precision digits (= 4)
local function lowPrecision(real)
    local str = string.format("%." ..digits.."f",real)
    local n = #str
    while string.sub(str,n,n) == "0" do
        n = n-1
    end
    if string.sub(str,n,n) == "." then n = n-1 end
    local rep = string.sub(str,1,n)
    if rep == "-0" then rep = "0" end
    return rep
end


-- choose the seed
local function seed( choice )
	local z3 = newComplex( scale/2*(tenthRoot[1].r - phi/2), scale/2*tenthRoot[1].i)
	local z4 = newComplex( scale*(tenthRoot[1].r-1/2), scale*tenthRoot[1].i )
	if choice == "counter gnomon" then -- counter clockwise gnomon
		-- the -scale*phi/2 is to center
		setoftiles = {{1, z3, newComplex(scale*phi/2,0), newComplex(-scale*phi/2,0)}}
	elseif choice == "gnomon" then -- clockwise gnomon
		setoftiles = {{2, z3, newComplex(-scale*phi/2,0), newComplex(scale*phi/2,0)}} 
	elseif choice == "counter golden" then -- counter clockwise golden triangle
		setoftiles = {{3, newComplex(-scale/2,0), z4, newComplex(scale/2,0)}}
	elseif choice == "golden" then -- clockwise golden triangle
		setoftiles = {{4, newComplex(-scale/2,0), newComplex(scale/2,0), z4}}
	elseif choice == "wheel" then -- the wheel
		for k = 1, 9 do
			if (k % 2 == 0) then
				setoftiles[k] = {4, newComplex(0,0), newComplex(scale*tenthRoot[k].r, scale*tenthRoot[k].i) , newComplex(scale*tenthRoot[k+1].r, scale*tenthRoot[k+1].i)}
			else
				setoftiles[k] = {3, newComplex(0,0), newComplex(scale*tenthRoot[k+1].r, scale*tenthRoot[k+1].i), newComplex(scale*tenthRoot[k].r, scale*tenthRoot[k].i)}
			end
		end
		setoftiles[10] = {4, newComplex(0, 0), newComplex(scale, 0), newComplex(scale*tenthRoot[1].r, scale*tenthRoot[1].i)}
	else
		-- if none of the 5 predetermined options is give, one assume that a legal set of tiles is given
		setoftiles = choice
		-- error("invalid choice")
	end
end

seed("wheel")


-- replacement procedure for Robinson triangles
local function selfsim( R )
	local t = R[1]
	local a, b, c = newComplex(homothetyfactor*R[2].r, homothetyfactor*R[2].i), newComplex(homothetyfactor*R[3].r, homothetyfactor*R[3].i), newComplex(homothetyfactor*R[4].r, homothetyfactor*R[4].i)
	local d = newComplex(invphi*b.r + invphisq*c.r, invphi*b.i + invphisq*c.i)
	local e = newComplex(invphi*c.r + invphisq*a.r, invphi*c.i + invphisq*a.i)
	local f = newComplex(invphi*a.r + invphisq*b.r, invphi*a.i + invphisq*b.i)
	if t == 1 then
		return {{1, d, a, b},
			{4, c, d, a}}
	elseif t == 2 then
		return {{2, d, a, b},
			{3, c, d, a}}
	elseif t == 3 then
		return {{4, b, f, e},
			{3, b, c, e},
			{1, f, e, a}}
	else
		return {{3, b, f, e},
			{4, b, c, e},
			{2, f, e, a}}
	end
end


-- iteratively construct the full list of Robinson triangles
for k = 1, iterations do -- iterate
	local tempS = {} -- temp variable
	for j = 1, #setoftiles do -- for each j element of setoftiles
		--[[for t, v in ipairs(selfsim(setoftiles[j])) do -- do selfsim(j), obtains 2 or 3 triples, for each thus triple
			table.insert(tempS, v) -- add it to the new list
		end--]]
		local tempT = selfsim(setoftiles[j])
		for m = 1, #tempT do
			tempS[#tempS+1] = tempT[m]
		end
	end
	setoftiles = tempS -- setoftiles is now the new list
end


-- draw the Robinson tilling, TikZ version
local function DrawRobinson()
	-- stock the picture code in a table, send it only once to TeX
	local drawing = {"\\begin{tikzpicture}%\n"}
	for j = 1, #setoftiles do
		local t, a, b, c = setoftiles[j][1], setoftiles[j][2], setoftiles[j][3], setoftiles[j][4]
		-- add the triangle to the drawing table
		drawing[j+1] =  "\\draw ("..lowPrecision(a.r)..","..lowPrecision(a.i)..") -- ("..lowPrecision(b.r)..","..lowPrecision(b.i)..") -- ("..lowPrecision(c.r)..","..lowPrecision(c.i)..") -- cycle;%\n"
	end
	drawing[#drawing+1] = "\\end{tikzpicture}%\n"
	tex.sprint(table.unpack(drawing))
end


-- draw the Robinson tilling, l3draw version
local function DrawRobinsonl3()
	-- stock the picture code in a table, send it only once to TeX
	tex.sprint("\\ExplSyntaxOn%\n")
	local drawing = {"\\draw_begin:%\n"}
	for j = 1, #setoftiles do
		local t, a, b, c = setoftiles[j][1], setoftiles[j][2], setoftiles[j][3], setoftiles[j][4]
		-- add the triangle to the drawing table
		drawing[j+1] = "\\draw_path_moveto:n {"..a.r.."cm ,"..a.i.."cm} \\draw_path_lineto:n {"..b.r.."cm,"..b.i.."cm} \\draw_path_lineto:n {"..c.r.."cm,"..c.i.."cm} \\draw_path_close:%\n"
	end
	drawing[#drawing+1] = "\\draw_path_use_clear:n { stroke }%\n"
	drawing[#drawing+1] = "\\draw_end:%\n"
	tex.sprint(table.unpack(drawing))
	tex.sprint("\\ExplSyntaxOff%\n")
end


-- draw the Robinson tilling, pgf version
local function DrawRobinsonpgf()
	-- stock the picture code in a table, send it only once to TeX
	local drawing = {"\\begin{pgfpicture}%\n"}
	for j = 1, #setoftiles do
		local t, a, b, c = setoftiles[j][1], setoftiles[j][2], setoftiles[j][3], setoftiles[j][4]
		-- add the triangle to the drawing table
		drawing[j+1] = "\\pgfpathmoveto{\\pgfpoint{"..lowPrecision(a.r).." cm}{"..lowPrecision(a.i).." cm}} \\pgfpathlineto{\\pgfpoint{"..lowPrecision(b.r).." cm}{"..lowPrecision(b.i).." cm}} \\pgfpathlineto{\\pgfpoint{"..lowPrecision(c.r).." cm}{"..lowPrecision(c.i).." cm}} \\pgfpathclose%\n"
	end
	drawing[#drawing+1] = "\\pgfusepath{stroke}%\n"
	drawing[#drawing+1] = "\\end{pgfpicture}%\n"
	tex.sprint(table.unpack(drawing))
end


-- draw the Robinson tilling, luadraw version
local function DrawRobinsonld()
	-- initialisation of the luadraw environment
	local w = 1.2*scale*homothetyfactor^iterations
	local g = graph:new{margin={0,0,0,0}, window={-w, w, -w, w}}
	for j = 1, #setoftiles do
		local t, a, b, c = setoftiles[j][1], setoftiles[j][2], setoftiles[j][3], setoftiles[j][4]
		-- filldraw the triangles
		g:Dpolyline({Z(a.r,a.i), Z(b.r,b.i), Z(c.r,c.i)}, true)
	end	
	g:Sendtotex()
end

-- draw the Robinson tiling, MetaPost version
local function DrawRobinsonMP()
  local mp = { "beginfig(1);" }
  for j = 1, #setoftiles do
    local t, a, b, c = setoftiles[j][1], setoftiles[j][2], setoftiles[j][3], setoftiles[j][4]
    -- filldraw the triangles
    mp[j+1] = ("draw ((%f,%f)--(%f,%f)--(%f,%f)--cycle) scaled 28.3;"):format(a.r, a.i, b.r, b.i, c.r, c.i)
  end
  mp[#mp+1] = "endfig;"
  luamplib.process_mplibcode(table.concat(mp), "")
end


return {
	RobinsonTikZ = DrawRobinson,
	Robinsonl3 = DrawRobinsonl3,
	Robinsonpgf = DrawRobinsonpgf,
	Robinsonld = DrawRobinsonld,
	RobinsonMP = DrawRobinsonMP,
}