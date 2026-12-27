local M = {}

local EXTENSIONS = { "h", "hh", "hpp", "hxx", "inl", "ipp", "tpp", "c", "cc", "cpp", "cxx" }
local ROOT_MARKERS = { ".git", "compile_commands.json", "compile_flags.txt", "CMakeLists.txt" }
local SKIP_DIRS = { [".git"] = true, [".cache"] = true, build = true, node_modules = true }

local function is_cpp_path(path)
  return vim.tbl_contains(EXTENSIONS, vim.fn.fnamemodify(path, ":e"))
end

local function project_files(root)
  local files = {}
  local entries = vim.fs.dir(root, {
    depth = math.huge,
    skip = function(dir)
      return not SKIP_DIRS[vim.fs.basename(dir)]
    end,
  })

  for name, kind in entries do
    if kind == "file" and is_cpp_path(name) then
      files[#files + 1] = vim.fs.joinpath(root, name)
    end
  end

  return files
end

-- Old and new include paths as seen from every directory that contains both files.
local function compute_replacements(root, old_path, new_path, files)
  local replacements = {}

  for dir in vim.fs.parents(old_path) do
    local old_rel = vim.fs.relpath(dir, old_path)
    local new_rel = vim.fs.relpath(dir, new_path)

    if old_rel and new_rel then
      local bare = not old_rel:find("/", 1, true)
      local ambiguous = bare
        and vim.iter(files):any(function(file)
          return file ~= new_path and vim.fs.basename(file) == old_rel
        end)

      if not ambiguous then
        table.insert(replacements, 1, { old = old_rel, new = new_rel, quoted_only = bare })
      end
    end

    if dir == root then
      break
    end
  end

  return replacements
end

local function relative_path(dir, target)
  local up = ""

  while not vim.fs.relpath(dir, target) do
    dir = vim.fs.dirname(dir)
    up = up .. "../"
  end

  return up .. vim.fs.relpath(dir, target)
end

local function rewrite_line(line, file, old_path, new_path, replacements)
  local prefix, include, suffix = line:match('^(%s*#%s*include%s*[<"])([^>"]+)([>"].*)$')
  if not include then
    return nil
  end

  local quoted = prefix:sub(-1) == '"'
  local dir = vim.fs.dirname(file)

  if quoted and vim.fs.normalize(vim.fs.joinpath(dir, include)) == old_path then
    return prefix .. relative_path(dir, new_path) .. suffix
  end

  for _, item in ipairs(replacements) do
    if quoted or not item.quoted_only then
      if include == item.old then
        return prefix .. item.new .. suffix
      end

      if vim.endswith(include, "/" .. item.old) then
        return prefix .. include:sub(1, -#item.old - 1) .. item.new .. suffix
      end
    end
  end

  return nil
end

local function rewrite_lines(lines, ...)
  local changed = false

  for index, line in ipairs(lines) do
    local rewritten = rewrite_line(line, ...)
    if rewritten and rewritten ~= line then
      lines[index] = rewritten
      changed = true
    end
  end

  return changed
end

local function update_file(file, old_path, new_path, replacements)
  local bufnr = vim.fn.bufnr("^" .. vim.fn.fnameescape(file) .. "$")

  if bufnr == -1 or not vim.api.nvim_buf_is_loaded(bufnr) then
    -- Binary mode keeps CRLF and a missing final newline as they are.
    local lines = vim.fn.readfile(file, "b")
    if not rewrite_lines(lines, file, old_path, new_path, replacements) then
      return false
    end
    return vim.fn.writefile(lines, file, "b") == 0
  end

  local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
  if not rewrite_lines(lines, file, old_path, new_path, replacements) then
    return false
  end

  -- Leave buffers with unsaved work for the user to write.
  local was_modified = vim.bo[bufnr].modified
  vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, lines)
  if not was_modified then
    vim.api.nvim_buf_call(bufnr, function()
      vim.cmd("silent noautocmd write")
    end)
  end

  return true
end

function M.on_node_renamed(data)
  local old_path = vim.fs.normalize(data.old_name)
  local new_path = vim.fs.normalize(data.new_name)

  if not is_cpp_path(old_path) or not is_cpp_path(new_path) then
    return
  end

  local root = vim.fs.root(new_path, ROOT_MARKERS) or vim.fs.dirname(new_path)
  local files = project_files(root)
  local replacements = compute_replacements(root, old_path, new_path, files)
  local changed = 0

  for _, file in ipairs(files) do
    if update_file(file, old_path, new_path, replacements) then
      changed = changed + 1
    end
  end

  if changed > 0 then
    vim.notify(("Updated includes in %d file(s)"):format(changed))
  end
end

function M.setup()
  local api = require("nvim-tree.api")
  api.events.subscribe(api.events.Event.NodeRenamed, M.on_node_renamed)
end

return M
