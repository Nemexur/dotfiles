local picker = {}
local home = os.getenv("HOME")
local config = os.getenv("REX_CONFIG") or ((os.getenv("XDG_CONFIG_HOME") or (home .. "/.config")) .. "/rex/init.lua")
local script = (config:match("^(.*)/") or ".") .. "/project-picker.sh"

function picker.open(ctx, sessions, roots, command_path)
    if not ctx.client_id or not ctx.session_id then
        error("Project picker needs an active Rex app and session", 0)
    end

    local json, err = rex.json.encode(sessions)
    if not json then
        error(err, 0)
    end
    local candidates = os.tmpname()
    local file, open_err = io.open(candidates, "wb")
    if not file then
        error(open_err, 0)
    end
    local written, write_err = file:write(json)
    file:close()
    if not written then
        os.remove(candidates)
        error(write_err, 0)
    end

    local command = {
        "bash",
        script,
        "--sessions-file",
        candidates,
        "--client",
        ctx.client_id,
        "--session",
        ctx.session_id,
    }
    for _, root in ipairs(roots) do
        table.insert(command, "--path")
        table.insert(command, root)
    end

    local result, create_err = rex.session.new_layer({
        session_id = ctx.session_id,
        bounds = { 0.15, 0.15, 0.70, 0.70 },
        focus = true,
        layout = {
            block = {
                flavor = "com.superlogical.terminal.shell",
                options = {
                    shell = "none",
                    login = false,
                    interactive = false,
                    command = command,
                    cwd = home,
                    env = { PATH = command_path },
                    exit = { on_completion = true },
                },
            },
        },
    })
    if not result then
        os.remove(candidates)
        error(create_err, 0)
    end
end

return picker
