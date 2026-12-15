local u = require("utils")

-- Undo custom mappings
u.map("n", "<CR>", "<CR>", { buffer = 0, noremap = true })
