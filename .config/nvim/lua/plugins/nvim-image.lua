return {
    "3rd/image.nvim",
    build = false,
    cmd = "IMAG",
    opts = {
        backend = "kitty",
        processor = "magick_cli",
        integrations = {
            markdown = {
                enabled = true,
                download_remote_images = true,
                filetypes = { "markdown", "vimwiki" },
                only_render_image_at_cursor = true,
                only_render_image_at_cursor_mode = "inline",
            },
            html = {
                enabled = true,
                filetypes = { "html", "xhtml", "htm", "markdown" },
                only_render_image_at_cursor = true,
                only_render_image_at_cursor_mode = "inline",
            }
        },
        max_height_window_percentage = 50,
    },

    config = function(_, opts)
        local image = require("image")
        
        image.setup(opts)
        
        image.clear()
        image.disable()

        vim.api.nvim_create_user_command("IMAG", function(args)
            local cmd = args.args:lower()
            local current_buf = vim.api.nvim_get_current_buf()
            
            if cmd == "enable" then
                image.enable()
                print("Image (Cursor Mode): Enabled")
                
            elseif cmd == "disable" then
                image.clear()
                image.disable()

                local namespaces = vim.api.nvim_get_namespaces()
                if namespaces["image.nvim"] then
                    vim.api.nvim_buf_clear_namespace(current_buf, namespaces["image.nvim"], 0, -1)
                end
                
                vim.cmd("redraw!")
                print("Image: Disabled")
            else
                print("Usage: :IMAG enable | :IMAG disable")
            end
        end, {
            nargs = 1,
            complete = function()
                return { "enable", "disable" }
            end,
        })
    end
}
