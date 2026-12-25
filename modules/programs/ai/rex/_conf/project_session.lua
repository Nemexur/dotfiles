local sessions = require("sessions")
local projects = require("projects")
local picker = require("project_picker")

rex.action({
    name = "project_session",
    title = "Open Project Session…",
    args = { directory = "string?", paths = "array?", show = "boolean?" },
    run = function(ctx, args)
        local all = sessions.list()
        local choice = args.directory
        if not choice then
            picker.open(ctx, sessions.items(all), projects.search_paths(args.paths), projects.command_path)
            return
        end

        local id
        if choice:sub(1, 4) == "rex:" then
            id = sessions.require(all, choice:sub(5), true)
        else
            local directory = projects.resolve(choice)
            local label = projects.label(directory)
            id = sessions.find(all, label) or sessions.create_project(label, directory)
        end

        if args.show ~= false then
            sessions.show(id, ctx.client_id)
        end
        return { session_id = id }
    end,
})
