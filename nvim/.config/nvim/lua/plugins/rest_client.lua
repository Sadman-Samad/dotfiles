return {
  {
    "mistweaverco/kulala.nvim",
    -- Pinned: v6+ requires the closed-source kulala-core backend (license token);
    -- v5.3.4 runs requests with plain curl.
    version = "v5.3.4",
    ft = { "http", "rest" },
    opts = {
      global_keymaps = true,
      global_keymaps_prefix = "<leader>R",
      kulala_keymaps = true,
      kulala_keymaps_prefix = "",
    },
  },
}
