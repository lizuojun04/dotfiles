local M = {
    "karb94/neoscroll.nvim",
    opts = {},
}

function M.config()
    require('neoscroll').setup({
        mappints = {
            '<C-e>', '<C-y>',
            '<C-d>', '<C-u>',
            '<C-f>', '<C-b>',
        },
        hide_cursor_between_pages = true,
        hide_cursor = true,          -- Hide cursor while scrolling
        stop_eof = true,             -- Stop at <EOF> when scrolling downwards
        respect_scrolloff = false,   -- Stop scrolling when the cursor reaches the scrolloff margin of the file
        cursor_scrolls_alone = true, -- The cursor will keep on scrolling even if the window cannot scroll further
        duration_multiplier = 1.0,   -- Global duration multiplier
        -- easing = 'linear',           -- Default easing function
        easing = 'cubic',           -- Default easing function
        pre_hook = nil,              -- Function to run before the scrolling animation starts
        post_hook = nil,             -- Function to run after the scrolling animation ends
        performance_mode = false,    -- Disable "Performance Mode" on all buffers.
        ignored_events = {           -- Events ignored while scrolling
            'WinScrolled', 'CursorMoved'
        },
})
end

return M
