local state = {
	cwd = "",
	text = "",
	color = "green",
}

local function refresh_disk(cwd)
	local p = io.popen(string.format("df -B1 -P %q 2>/dev/null", cwd))
	if not p then return end
	local out = p:read("*a")
	p:close()

	local line2 = out and out:match("\n([^\r\n]+)")
	if not line2 then return end

	local _, _, avail_str, cap_str = line2:match("^%S+%s+(%d+)%s+(%d+)%s+(%d+)%s+(%d+)%%")
	local avail, cap = tonumber(avail_str), tonumber(cap_str)
	if not avail or not cap then return end

	local gb = avail / (1024 ^ 3)
	local size_str = gb >= 1
		and string.format("%.1fG", gb)
		or string.format("%.0fM", avail / (1024 ^ 2))

	state.color = cap >= 90 and "red" or (cap >= 80 and "yellow" or "green")
	state.text = string.format("%s free (%d%% used)", size_str, cap)
end

return {
	setup = function()
		Status:children_add(function()
			local cwd = tostring(cx.active.current.cwd)
			if cwd ~= state.cwd then
				state.cwd = cwd
				refresh_disk(cwd)
			end

			if state.text == "" then
				return ui.Span("")
			end
			return ui.Span("  " .. state.text .. "  "):fg(state.color)
		end, 5000, Status.RIGHT)
	end,
}
