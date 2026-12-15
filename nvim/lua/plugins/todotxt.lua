return {
  "phrmendes/todotxt.nvim",
  cmd = { "TodoTxt", "DoneTxt" },
  opts = function()
    local tasks = require("jwrfs").dir("Tasks")

    return {
      todotxt = tasks .. "/todo.txt",
      donetxt = tasks .. "/done.txt",
    }
  end,
}
