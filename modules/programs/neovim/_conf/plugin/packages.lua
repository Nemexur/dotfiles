local packages = { "nvim.undotree", "cfilter", "nvim.difftool" }

for _, p in ipairs(packages) do
    vim.cmd("packadd " .. p)
end
