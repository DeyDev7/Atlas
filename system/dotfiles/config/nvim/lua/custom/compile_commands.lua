-- Generates a compile_commands.json for the current C/C++ project and restarts clangd.
--
-- Sources, in order: an existing database, CMake (if cmake is installed), Meson (if
-- installed), or compiledb for Makefile projects (`pipx install compiledb`). When the
-- database lives in `build/`, a symlink is created at the project root because that is
-- where clangd looks for it.
local M = {}

local uv = vim.uv or vim.loop

local function notify(msg, level)
	vim.notify(msg, level or vim.log.levels.INFO, { title = "compile_commands" })
end

local function exists(path)
	return uv.fs_stat(path) ~= nil
end

local function executable(name)
	return vim.fn.executable(name) == 1
end

local markers = { "compile_commands.json", "CMakeLists.txt", "meson.build", "Makefile", "makefile", ".git" }

local function project_root(bufnr)
	local name = vim.api.nvim_buf_get_name(bufnr)
	local start = name ~= "" and vim.fs.dirname(name) or vim.fn.getcwd()
	return vim.fs.root(start, markers) or start
end

local function restart_clangd()
	vim.schedule(function()
		pcall(vim.cmd, "silent! LspRestart clangd")
	end)
end

local function link_into_root(root, db_path)
	local target = vim.fs.joinpath(root, "compile_commands.json")
	if vim.fs.normalize(db_path) == vim.fs.normalize(target) then
		return true
	end
	-- Never overwrite a database the user manages themselves.
	if exists(target) then
		return true
	end
	local ok, err = uv.fs_symlink(db_path, target)
	if not ok then
		notify("Could not symlink " .. target .. ": " .. tostring(err), vim.log.levels.ERROR)
		return false
	end
	return true
end

local function done(root, db_path)
	local target = vim.fs.joinpath(root, "compile_commands.json")
	-- A real database at the project root takes precedence; never replace it.
	if exists(target) and vim.fs.normalize(target) ~= vim.fs.normalize(db_path) then
		notify("Using existing " .. target)
		restart_clangd()
		return
	end
	if link_into_root(root, db_path) then
		notify("compile_commands.json ready: " .. db_path)
		restart_clangd()
	end
end

local function run(cmd, cwd, on_success)
	vim.system(cmd, { cwd = cwd, text = true }, function(out)
		vim.schedule(function()
			if out.code ~= 0 then
				local stderr = (out.stderr or ""):sub(-1200)
				notify(("%s failed (exit %d)\n%s"):format(cmd[1], out.code, stderr), vim.log.levels.ERROR)
				return
			end
			on_success()
		end)
	end)
end

---@param force boolean regenerate even when a database already exists
function M.generate(force)
	local root = project_root(0)
	local root_db = vim.fs.joinpath(root, "compile_commands.json")
	local build_db = vim.fs.joinpath(root, "build", "compile_commands.json")

	if not force and exists(root_db) then
		notify("Using existing " .. root_db)
		restart_clangd()
		return
	end

	if exists(build_db) then
		done(root, build_db)
		return
	end

	if exists(vim.fs.joinpath(root, "CMakeLists.txt")) then
		if not executable("cmake") then
			notify("cmake is not installed; install it or generate compile_commands.json manually", vim.log.levels.WARN)
			return
		end
		notify("Configuring CMake in " .. root .. "/build ...")
		run({
			"cmake",
			"-S",
			root,
			"-B",
			vim.fs.joinpath(root, "build"),
			"-DCMAKE_EXPORT_COMPILE_COMMANDS=ON",
		}, root, function()
			if exists(build_db) then
				done(root, build_db)
			else
				notify("CMake finished but produced no compile_commands.json", vim.log.levels.ERROR)
			end
		end)
		return
	end

	if exists(vim.fs.joinpath(root, "meson.build")) then
		if not executable("meson") then
			notify("meson is not installed; install it or generate compile_commands.json manually", vim.log.levels.WARN)
			return
		end
		notify("Setting up Meson build dir in " .. root .. "/build ...")
		local build_dir = vim.fs.joinpath(root, "build")
		-- `--reconfigure` keeps an existing build dir consistent instead of leaving a
		-- freshly truncated (empty) compile_commands.json behind.
		local args = { "meson", "setup" }
		if exists(vim.fs.joinpath(build_dir, "meson-private", "coredata.dat")) then
			table.insert(args, "--reconfigure")
		end
		table.insert(args, build_dir)
		run(args, root, function()
			if exists(build_db) then
				done(root, build_db)
			else
				notify("Meson finished but produced no compile_commands.json", vim.log.levels.ERROR)
			end
		end)
		return
	end

	if exists(vim.fs.joinpath(root, "Makefile")) or exists(vim.fs.joinpath(root, "makefile")) then
		if not executable("compiledb") then
			notify("compiledb is not installed; run `pipx install compiledb`", vim.log.levels.WARN)
			return
		end
		notify("Parsing `make --dry-run` with compiledb ...")
		run({ "compiledb", "-n", "make" }, root, function()
			if exists(root_db) then
				done(root, root_db)
			else
				notify("compiledb did not create compile_commands.json", vim.log.levels.ERROR)
			end
		end)
		return
	end

	notify("No CMakeLists.txt, meson.build or Makefile found in " .. root, vim.log.levels.WARN)
end

function M.setup()
	vim.api.nvim_create_user_command("CompileCommands", function(args)
		M.generate(args.bang)
	end, { bang = true, desc = "Generate/symlink compile_commands.json and restart clangd" })

	vim.keymap.set("n", "<leader>cg", function()
		M.generate(false)
	end, { desc = "[C]ode [G]enerate compile_commands.json" })
end

return M
