require('Comment').setup {
    ---Add a space b/w comment and the line
    padding = true,
    ---Whether the cursor should stay at its position
    sticky = true,
    ---Lines to be ignored while (un)comment
    ignore = nil,
    ---LHS of toggle mappings in NORMAL mode
    toggler = {
        ---Line-comment toggle keymap
        line = 'gcc',
        ---Block-comment toggle keymap
        block = 'gbc',
    },
    ---LHS of operator-pending mappings in NORMAL and VISUAL mode
    opleader = {
        ---Line-comment keymap
        line = 'gc',
        ---Block-comment keymap
        block = 'gb',
    },
    ---LHS of extra mappings
    extra = {
        ---Add comment on the line above
        above = 'gcO',
        ---Add comment on the line below
        below = 'gco',
        ---Add comment at the end of line
        eol = 'gcA',
    },
    ---Enable keybindings
    ---NOTE: If given `false` then the plugin won't create any mappings
    mappings = {
        ---Operator-pending mapping; `gcc` `gbc` `gc[count]{motion}` `gb[count]{motion}`
        basic = true,
        ---Extra mapping; `gco`, `gcO`, `gcA`
        extra = true,
    },
    ---Function to call before (un)comment
    -- nvim 0.11+에서 get_parser는 파서가 없으면 에러 대신 nil을 반환하는데,
    -- Comment.nvim의 ft.calculate는 pcall 실패만 가정해서 tree:children()에서
    -- nil 인덱스로 죽는다(TS 파서 없는 filetype에서 gc가 통째로 무동작).
    -- 파서가 없으면 여기서 &commentstring을 돌려줘 ft.calculate를 건너뛴다.
    pre_hook = function()
        local ok, parser = pcall(vim.treesitter.get_parser, 0)
        if not ok or parser == nil then
            return vim.bo.commentstring
        end
    end,
    ---Function to call after (un)comment
    post_hook = nil,
}
