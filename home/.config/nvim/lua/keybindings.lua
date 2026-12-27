require "helpers/globals"
require "helpers/keyboard"

local function custom_hover()
  local filetype = vim.bo.filetype
  if filetype == "rust" then
    -- Call RustLsp for Rust files
    vim.cmd.RustLsp({'hover', 'actions'})
  else
    -- Call the default hover function for other files
    vim.lsp.buf.hover()
  end
end

-- Send a file/line reference to the running Pi session.
vim.api.nvim_create_user_command('Pi', function(opts)
  local file = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(0), ':.')
  if file == '' then
    vim.notify('Pi requires a named file', vim.log.levels.ERROR)
    return
  end

  local socket = vim.env.PI_NVIM_SOCKET
  if not socket or socket == '' then
    vim.notify('Set PI_NVIM_SOCKET to the Pi socket path', vim.log.levels.ERROR)
    return
  end
  local prompt = string.format(
    'In %s, inspect lines %d-%d%s', file, tonumber(opts.line1), tonumber(opts.line2),
    opts.args ~= '' and (': ' .. opts.args) or '.'
  )
  local pipe = vim.uv.new_pipe(false)
  pipe:connect(socket, function(err)
    if err then
      pipe:close()
      vim.schedule(function() vim.notify('Could not connect to Pi: ' .. err, vim.log.levels.ERROR) end)
      return
    end
    pipe:write(prompt .. '\n', function(write_err)
      pipe:close()
      if write_err then
        vim.schedule(function() vim.notify('Could not send prompt to Pi: ' .. write_err, vim.log.levels.ERROR) end)
      else
        vim.schedule(function() vim.notify('Sent line reference to Pi') end)
      end
    end)
  end)
end, { range = true, nargs = '*' })

-- LSP, declaration
nm('gD', '<Cmd>lua vim.lsp.buf.declaration()<CR>')

-- LSP, definition
nm('gd', '<Cmd>lua vim.lsp.buf.definition()<CR>')

-- LSP, hover
vim.api.nvim_set_keymap('n', '<F1>', '', {
  noremap = true,
  silent = true,
  callback = custom_hover
})

-- LSP, toggle inlay hints
nm('<F3>', '<Cmd>lua vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled())<CR>')

-- LSP,  implementation
nm('gi', '<cmd>lua vim.lsp.buf.implementation()<CR>')

-- LSP, signature_help
nm('<C-k>', '<cmd>lua vim.lsp.buf.signature_help()<CR>')

-- LSP, type definition
nm('gy', '<cmd>lua vim.lsp.buf.type_definition()<CR>')

-- LSP, rename
nm('<F2>', '<cmd>lua vim.lsp.buf.rename()<CR>')

-- LSP, code action
nm('<F5>', '<cmd>lua vim.lsp.buf.code_action()<CR>')

-- LSP, references
nm('gr', '<cmd>lua vim.lsp.buf.references()<CR>')

-- LSP, prev
nm('[g', '<cmd>lua vim.diagnostic.goto_prev()<CR>')

-- LSP, next
nm(']g', '<cmd>lua vim.diagnostic.goto_next()<CR>')

-- LSP, auto format
nm('<leader>af', "<cmd>lua vim.lsp.buf.format()<CR>")

-- Telescope, Show recent files
nm('tp', '<cmd>Telescope oldfiles<CR>')

-- Telescope, Search for a file in project
nm('to', '<cmd>Telescope git_files<CR>')

-- Telescope, Show jumplist (previous locations)
nm('<leader>j', '<cmd>Telescope jumplist<CR>')

-- Telescope, Search for a file (ignoring git-ignore)
nm('<C-p>', '<cmd>Telescope find_files<CR>')

-- Telescope, Show git branches
nm('tb', '<cmd>Telescope git_branches<CR>')

-- Telescope, Find a string in project
nm('<leader>F', '<cmd>Telescope live_grep<CR>')

-- Telescope, Show all buffers
nm('<leader>o', '<cmd>Telescope buffers<CR>')

-- Telescope, Show all commands
nm('<leader>;', '<cmd>Telescope commands<CR>')

-- Telescope, Search for dynamic symbols
nm('<leader>s', '<cmd>Telescope lsp_dynamic_workspace_symbols<CR>')

-- Telescope, Searc marks
nm('<leader>m', '<cmd>Telescope marks mark_type=global<CR>')

-- Toggle file explorer
nm('<leader>ne', '<cmd>NeoTreeFocusToggle<CR>')

-- Turn off search highlight and close quickfig
nm('<leader><leader>', ':call SmartRefresh() | nohlsearch<CR>')

-- To next quickfix line
nm('<F6>', ':cn<CR>')

-- Close buffer
nm('<leader>x', ':bd<CR>')

-- Save and close all buffers, reopen the current one
nm('<leader>X', ':wall | %bd | e#<CR>')

-- Save
nm('<leader>w', ':w<CR>')
nm('<leader>W', ':wall<CR>')

-- Split line under cursor
nm('K', 'i<CR><Esc>')

-- Search current visual selection
vm('//', 'y/\\V<C-R>=escape(@",\'/\\\')<CR><CR>')

-- Copy/Paste
vm('<leader>y', '"+y')
nm('<leader>p', '"+p')
nm('<leader>P', '"+P')

-- Copy the whole buffer to clipboard
nm('<leader>ay', 'gg"+yG')

-- Search
vim.api.nvim_create_user_command('Grep', function(opts)
  vim.cmd('silent grep! ' .. opts.args)
  vim.cmd('copen')
  vim.cmd('redraw')
end, { nargs = 1 })
vim.api.nvim_set_keymap('n', '<leader>f', ':Grep ', { noremap = true })

-- Trouble
nm('<leader>g', "<cmd>Trouble local_errors toggle<cr>")
nm('<leader>G', "<cmd>Trouble local_warnings toggle<cr>")

-- Leap
vim.api.nvim_set_keymap('n', '<F4>', '<Plug>(leap)', {noremap = true, silent = true})

-- vim:tabstop=2 shiftwidth=2 expandtab syntax=lua foldmethod=marker foldlevelstart=0 foldlevel=0
