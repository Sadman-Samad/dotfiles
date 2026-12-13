return {
  {
    "catppuccin/nvim",
    name = "catppuccin",
    priority = 1000,
    init = function()
      vim.api.nvim_create_autocmd("ColorScheme", {
        group = vim.api.nvim_create_augroup("user_transparent_bg", { clear = true }),
        pattern = "catppuccin*",
        callback = function()
          for _, group in ipairs({ "Normal", "NormalNC", "NormalSB", "NormalFloat", "SignColumn", "FoldColumn", "EndOfBuffer" }) do
            local hl = vim.api.nvim_get_hl(0, { name = group, link = false })
            hl.bg = nil
            hl.ctermbg = nil
            vim.api.nvim_set_hl(0, group, hl)
          end
        end,
      })
    end,
    opts = {
      flavour = "mocha",
      transparent_background = true,
    }
  },
  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = "catppuccin"

    }
  }


}
