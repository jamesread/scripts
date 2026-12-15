local M = {}

-- Find a directory in jwrFs, eg: "Notes". Prefer /jwrFs/<name>, falling back to
-- ~/jwrFs/<name>. Having both is an error, as it would be ambiguous which one
-- holds the real files.
function M.dir(name)
	local primary = "/jwrFs/" .. name
	local fallback = vim.fn.expand("~/jwrFs/") .. name
	local has_primary = vim.fn.isdirectory(primary) == 1
	local has_fallback = vim.fn.isdirectory(fallback) == 1

	if has_primary and has_fallback then
		error(("Both %s and %s exist, only one is allowed"):format(primary, fallback), 0)
	end

	return has_primary and primary or fallback
end

return M
