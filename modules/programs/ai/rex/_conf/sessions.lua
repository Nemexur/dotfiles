local sessions = {}

function sessions.list()
    local result, err = rex.call("session.list")
    if err then
        error(err, 0)
    end
    return result.sessions or {}
end

-- Labels need not be unique. Never silently choose the first match.
function sessions.find(all, name, allow_id)
    local id
    for _, session in ipairs(all) do
        if session.label == name or (allow_id and session.session_id == name) then
            if id then
                error("ambiguous session: " .. name, 0)
            end
            id = session.session_id
        end
    end
    return id
end

function sessions.require(all, name, allow_id)
    return sessions.find(all, name, allow_id) or error("session not found: " .. name, 0)
end

function sessions.items(all)
    local items = {}
    for _, session in ipairs(all) do
        table.insert(items, {
            id = "rex:" .. session.session_id,
            title = session.label,
            subtitle = "Rex session",
            icon = "terminal",
        })
    end
    return items
end

-- Must be called directly from an action, not through pcall or rex.invoke.
function sessions.pick(title, placeholder, items)
    if #items == 0 then
        return
    end
    local choice, why = rex.ui.pick({
        title = title,
        placeholder = placeholder,
        items = items,
    })
    if not choice and why ~= "cancelled" then
        rex.log("warn", title .. ": " .. (why or "no answer"))
    end
    return choice
end

function sessions.show(id, client_id)
    local _, err = rex.client.perform({
        client_id = client_id,
        action = "session.select",
        args = { session_id = id },
    })
    if err then
        error(err, 0)
    end
end

function sessions.create_project(label, directory)
    local function window()
        return {
            layout = {
                block = {
                    flavor = "com.superlogical.terminal.shell",
                    options = { cwd = directory },
                },
            },
        }
    end

    local created, err = rex.call("session.create", {
        label = label,
        -- Create 2 windows. One for a terminal and the other for an editor.
        initial_windows = { window(), window() },
    })
    if err then
        error(err, 0)
    end
    return created.session_id
end

return sessions
