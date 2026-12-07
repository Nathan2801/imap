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
		-- hack: a empty table is treated as an array, as lua does not differ
		-- between array and table.
		local is_list = true
		for k, v in pairs(t) do
			if type(k) ~= "number" then
				is_list = false
			end
		end
		if is_list then
			return dbg.list(t)
		else
			return dbg.table(t, n)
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

-- Table module
local tbl = {}

function tbl.extend(a, b, override)
	override = override or false
	for k, v in pairs(b) do
		if override then
			a[k] = v
		elseif a[k] == nil then
			a[k] = v
		end
	end
end

-- Program
function imap_directory(dir, file_filter_pattern)
	local imap = {}
	local ok, files = sh.list_files(dir)
	if not ok then
		return false, {}
	end
	for path in str.split_by_lines(files) do
		if #path == 0 then
			goto next_path
		end
		local ok, file_type = sh.file_type(path)
		if not ok then
			goto next_path
		end
		if file_type == "file" and str.contains(path, file_filter_pattern) then
			local ok, key = sh.base_name(path)
			if not ok then
				goto next_path
			end
			imap[key] = imap[key] or {}

			local ok, src = sh.read_file(path)
			if not ok then
				goto next_path
			end
			for line in str.split_by_lines(src) do
				local module = line:match("require[( ]\"(.*)\"")
				if module == nil then
					goto next_line
				end
				local ok, key = sh.base_name(path)
				if not ok then
					goto next_line
				end
				table.insert(imap[key], module)
				::next_line::
			end
		elseif file_type == "directory" then
			if path == dir then
				goto next_path
			end
			local ok, sub_imap = imap_directory(path, file_filter_pattern)
			if ok then
				-- fix: handle when sub folder has a file with same name as one
				-- already visited.
				tbl.extend(imap, sub_imap)
			end
		end
		::next_path::
	end
	return true, imap
end

function main()
	local ok, imap = imap_directory(arg[1], ".lua")
	if not ok then
		return 1
	end
	print(dbg.table(imap))
end

os.exit(main())
