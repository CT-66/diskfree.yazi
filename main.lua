
local state = {
	cwd = "",
	busy = false,
	text = "",
	color = "green",
}

local set_state = ya.sync(function(_, cwd, text, color)
	state.cwd = cwd
	state.text = text
	state.color = color
	state.busy = false
	ya.render()
end)

local clear_busy = ya.sync(function()
	state.busy = false
end)

return {
	setup = function()
		Status:children_add(function()
			local cwd = tostring(cx.active.current.cwd)

			if cwd ~= state.cwd and not state.busy then
				state.busy = true
				state.cwd = cwd
				ya.emit("plugin", { "diskfree", cwd })
			end

			if state.text == "" then
				return ui.Span("")
			end
			return ui.Span("  " .. state.text .. "  "):fg(state.color)
		end, 5000, Status.RIGHT)
	end,

	entry = function(_, job)
		local cwd = job.args and job.args[1]
		if not cwd then
			clear_busy()
			return
		end

		local child = Command("df"):arg({ "-B1", "-P", cwd }):stdout(Command.PIPED):spawn()
		if not child then
			clear_busy()
			return
		end
		local output = child:wait_with_output()
		if not output or not output.status.success then
			clear_busy()
			return
		end

		local lines = {}
		for line in output.stdout:gmatch("[^\r\n]+") do
			table.insert(lines, line)
		end
		if #lines < 2 then
			clear_busy()
			return
		end

		local _, _, avail_str, cap_str = lines[2]:match("^%S+%s+(%d+)%s+(%d+)%s+(%d+)%s+(%d+)%%")
		local avail = tonumber(avail_str)
		local cap = tonumber(cap_str)
		if not avail or not cap then
			clear_busy()
			return
		end

		local gb = avail / (1024 ^ 3)
		local size_str = gb >= 1
			and string.format("%.1f G", gb)
			or string.format("%.0f M", avail / (1024 ^ 2))

		local color = "green"
		if cap >= 90 then
			color = "red"
		elseif cap >= 80 then
			color = "yellow"
		end

		set_state(cwd, string.format("%s free (%d%%)", size_str, cap), color)
	end,
}
