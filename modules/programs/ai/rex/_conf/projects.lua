local projects = {}
local home = os.getenv("HOME")
local default_paths = { "~/Desktop", "~/Documents", "~/Developer", "~/.dotfiles" }

-- GUI-launched Rex may not inherit the Nix profile PATH from the shell.
projects.command_path = table.concat({
    home .. "/.local/bin",
    home .. "/.nix-profile/bin",
    "/etc/profiles/per-user/" .. (os.getenv("USER") or home:match("([^/]+)$")) .. "/bin",
    "/run/current-system/sw/bin",
    "/nix/var/nix/profiles/default/bin",
    os.getenv("PATH") or "/usr/bin:/bin",
}, ":")

local function expand_home(path)
    if path == "~" then
        return home
    end
    if path:sub(1, 2) == "~/" then
        return home .. path:sub(2)
    end
    return path
end

function projects.search_paths(paths)
    local expanded = {}
    for _, path in ipairs(paths or default_paths) do
        table.insert(expanded, expand_home(path))
    end
    return expanded
end

function projects.resolve(path)
    if path:sub(1, 4) == "dir:" then
        path = path:sub(5)
    end
    path = expand_home(path)

    local exists, err = rex.exec({ "test", "-d", path }, {
        env = { PATH = projects.command_path },
    })
    if not exists then
        error(err, 0)
    end
    if not exists.ok then
        error("not a directory: " .. path, 0)
    end

    local result, pwd_err = rex.exec({ "pwd", "-P" }, {
        cwd = path,
        env = { PATH = projects.command_path },
    })
    if not result then
        error(pwd_err, 0)
    end
    if not result.ok then
        error(result.stderr, 0)
    end
    return (result.stdout:gsub("\n$", ""))
end

function projects.label(directory)
    local name = directory:match("([^/]+)$") or "/"
    local parent = directory:match("^(.*)/[^/]+$") or "/"
    local parent_name = parent:match("([^/]+)$") or "/"
    return parent_name .. "/" .. name
end

return projects
