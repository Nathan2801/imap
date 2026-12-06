--- Include Map
-- Prints a json map of includes/imports for each file of your project.
--
-- requirements:
-- Lua 5.5
--                                                               (by Johnathan)
--                                                                    (w/o. AI)

--- Shell module
local sh = {}
sh.redirect_file = os.tmpname()
sh.redirect_suffix = " > "
sh.simple_file_type_table = {
	["regular file"] = "file",
}

function sh.exec(cmd)
	local ok, _, code = os.execute(cmd .. sh.redirect_suffix .. sh.redirect_file)
	if ok then
		local file = io.open(sh.redirect_file, "r")
		local stdout = file:read("a")
		stdout = stdout:sub(1, #stdout - 1)
		return true, stdout
	end
	return false, ""
end

function sh.read_file(file)
	return sh.exec("cat " .. file)
end

function sh.file_type(file)
	local ok, out = sh.exec("stat -c %F " .. file)
	if not ok then
		return false, ""
	end
	if sh.simple_file_type_table[out] ~= nil then
		return true, sh.simple_file_type_table[out]
	end
	return true, out
end

function sh.list_files(dir)
	return sh.exec("find " .. dir .. " -maxdepth 1")
end

function sh.base_name(path)
	return sh.exec("basename " .. path)
end

--- Debug module
local dbg = {}
dbg.indent_spaces = 4

function dbg.value(t, n)
	if type(t) == "string" then
		return string.format("\"%s\"", t)
	elseif type(t) == "table" then
		if #t > 0 then
			return dbg.list(t)
		else
			return dbg.table(t)
		end
	else
		return tostring(t)
	end
end

function dbg.list(t)
	local s = ""
	s = s .. "["

	for i, v in ipairs(t) do
		s = s .. dbg.value(v)
		if i < #t then
			s = s .. ", "
		end
	end

	s = s .. "]"
	return s
end

function dbg.table(t, n)
	n = n or 0

	local s = ""
	local indent = string.rep(" ", n*dbg.indent_spaces)
	local comma = false

	s = s .. "{\n"
	n = n + 1

	for k, v in pairs(t) do
		if comma then
			s = s .. ",\n"
		end
		comma = true
		local sub_indent = string.rep(" ", n*dbg.indent_spaces)
		s = s .. string.format("%s\"%s\": %s", sub_indent, k, dbg.value(v, n))
	end

	if comma then
		s = s .. "\n"
	end
	s = s .. indent .. "}"
	return s
end

-- String module
local str = {}

function str.contains(s, needle)
	return s:match(needle) ~= nil
end

function str.split_by_lines(s)
	return s:gmatch("[^\n]*")
end

-- Program
function main()
	local extension = ".lua"
	local directory = arg[1]
	local include_pattern = "require"
	local include_map = {}

	local ok, out = sh.list_files(directory)
	if not ok then
		return 1
	end
	for path in str.split_by_lines(out) do
		if #path == 0 then
			goto continue
		end
		local ok, file_type = sh.file_type(path)
		if not ok then
			goto continue
		end
		if file_type == "file" and str.contains(path, extension) then
			local ok, src = sh.read_file(path)
			if not ok then
				goto continue
			end
			for line in str.split_by_lines(src) do
				local module = line:match("require[( ]\"(.*)\"")
				if module == nil then
					goto continue
				end
				local ok, key = sh.base_name(path)
				if not ok then
					goto continue
				end
				include_map[key] = include_map[key] or {}
				table.insert(include_map[key], module)
			end
		end
		::continue::
	end
	print(dbg.table(include_map))
end

os.exit(main())
