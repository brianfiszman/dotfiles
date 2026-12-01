-- Exercise the real Neotest file mapping with project-local JavaScript runners.
-- Instrument the active adapter instances from neotest.config (not the original
-- require() return values) so failures include discovery, notifications, the
-- RunSpec, process result, and parsed test results.

local function wait_for(description, timeout_ms, predicate)
  print(("WAIT: %s"):format(description))
  local ready = vim.wait(timeout_ms, predicate, 100)
  assert(ready, ("Timed out waiting for %s"):format(description))
end

local root = vim.fn.getcwd()
local cases = {
  { adapter = "neotest-jest", project = "jest" },
  { adapter = "neotest-mocha", project = "mocha" },
}
if vim.v.vim_did_enter == 0 then
  vim.api.nvim_exec_autocmds("VimEnter", { modeline = false })
end

local neotest = require("neotest")
local config = require("neotest.config")
local lhs = (vim.g.mapleader or "\\") .. "tf"
-- Neotest opens result UI after each run. Keep the original editor window and
-- refocus it before dispatching the next framework's real file-test mapping.
local test_window = vim.api.nvim_get_current_win()
local original_notify = vim.notify
local captured_notifications = {}
local notification_level_names = {
  [vim.log.levels.TRACE] = "TRACE",
  [vim.log.levels.DEBUG] = "DEBUG",
  [vim.log.levels.INFO] = "INFO",
  [vim.log.levels.WARN] = "WARN",
  [vim.log.levels.ERROR] = "ERROR",
}

vim.notify = function(message, level, opts)
  if opts and opts.title == "Neotest" then
    local captured_level = level or vim.log.levels.INFO
    captured_notifications[#captured_notifications + 1] = {
      level = captured_level,
      level_name = notification_level_names[captured_level] or tostring(captured_level),
      message = type(message) == "string" and message or vim.inspect(message),
    }
  end
  return original_notify(message, level, opts)
end

local function get_adapter(name)
  for _, adapter in ipairs(config.adapters) do
    if adapter.name == name then
      return adapter
    end
  end
end

local function summarize_results(results)
  local summary = { passed = 0, failed = 0, skipped = 0, other = 0 }
  for _, result in pairs(results or {}) do
    if summary[result.status] ~= nil then
      summary[result.status] = summary[result.status] + 1
    else
      summary.other = summary.other + 1
    end
  end
  return summary
end

local function get_client()
  -- State's public adapter_ids() intentionally hides adapters until Neotest's
  -- discover_positions event has reached the state consumer. Keep the active
  -- client registry in diagnostics so a registered adapter with no tree is
  -- distinguishable from an adapter that was never selected.
  for i = 1, 20 do
    local name, value = debug.getupvalue(neotest.state.adapter_ids, i)
    if not name then
      break
    end
    if name == "tracker" and value then
      return value.client
    end
  end
  error("Could not inspect Neotest's active client")
end

local function summarize_positions(tree)
  if not tree then
    return nil
  end

  local root_position = tree:data()
  local summary = {
    id = root_position.id,
    name = root_position.name,
    path = root_position.path,
    type = root_position.type,
    tests = {},
  }
  for _, position in tree:iter() do
    if position.type == "test" then
      summary.tests[#summary.tests + 1] = {
        id = position.id,
        name = position.name,
        path = position.path,
      }
    end
  end
  table.sort(summary.tests, function(a, b)
    return a.id < b.id
  end)
  summary.test_count = #summary.tests
  return summary
end

local function capture_discovery(client, adapter_name, buffer, file)
  local registered_ids = neotest.state.adapter_ids()
  local registered = {}
  for _, adapter_id in ipairs(registered_ids) do
    registered[adapter_id] = true
  end

  local adapters = {}
  local expected_adapter_id
  local expected_positions
  for adapter_id, adapter in pairs(client._adapters or {}) do
    local full_tree = client._state and client._state:positions(adapter_id) or nil
    local buffer_tree = registered[adapter_id]
      and neotest.state.positions(adapter_id, { buffer = buffer }) or nil
    local full_positions = summarize_positions(full_tree)
    local buffer_positions = summarize_positions(buffer_tree)
    adapters[#adapters + 1] = {
      id = adapter_id,
      name = adapter.name,
      registered_in_state = registered[adapter_id] or false,
      positions = full_positions,
      buffer_positions = buffer_positions,
    }

    if adapter.name == adapter_name
        and buffer_positions
        and vim.fs.normalize(buffer_positions.path) == vim.fs.normalize(file) then
      expected_adapter_id = adapter_id
      expected_positions = buffer_positions
    end
  end
  table.sort(adapters, function(a, b)
    return a.id < b.id
  end)

  return {
    client_started = client._started,
    registered_adapter_ids = vim.deepcopy(registered_ids),
    adapters = adapters,
    expected_adapter_id = expected_adapter_id,
    expected_positions = expected_positions,
    ready = expected_adapter_id ~= nil and expected_positions.test_count == 2,
  }
end

local function notifications_at_or_above(min_level)
  return vim.tbl_filter(function(notification)
    return notification.level >= min_level
  end, captured_notifications)
end

local function has_notification(min_level, message_fragment, first_index)
  for index = first_index or 1, #captured_notifications do
    local notification = captured_notifications[index]
    if notification.level >= min_level
        and (not message_fragment or notification.message:find(message_fragment, 1, true)) then
      return true
    end
  end
  return false
end

local ok, failure = xpcall(function()
  wait_for("Neotest file-test mapping registration", 30000, function()
    return vim.fn.maparg(lhs, "n") ~= ""
  end)
  local client = get_client()

  for _, case in ipairs(cases) do
    local project = root .. "/tests/fixtures/neotest-js/" .. case.project
    local file = project .. "/sample.test.js"
    assert(vim.fn.filereadable(file) == 1, "Missing fixture: " .. file)
    assert(vim.api.nvim_win_is_valid(test_window),
      "Original JavaScript test editor window was closed by the previous Neotest run")
    vim.api.nvim_set_current_win(test_window)
    captured_notifications = {}
    vim.cmd("cd " .. vim.fn.fnameescape(project))
    vim.cmd("edit " .. vim.fn.fnameescape(file))
    vim.bo.filetype = "javascript"
    local buffer = vim.api.nvim_get_current_buf()
    local current_file = vim.fs.normalize(vim.api.nvim_buf_get_name(0))
    assert(current_file == vim.fs.normalize(file),
      ("Expected active test buffer %s, got %s"):format(file, current_file))

    local adapter = assert(get_adapter(case.adapter),
      "Active Neotest config has no adapter instance named " .. case.adapter)
    local original_build_spec = adapter.build_spec
    local original_results = adapter.results
    local diagnostics = {
      adapter = adapter.name,
      cwd_before_run = vim.fn.getcwd(),
      active_buffer = current_file,
      mapping = vim.fn.maparg(lhs, "n"),
      editor_window = test_window,
      buffer = buffer,
      discovery_at_open = capture_discovery(client, case.adapter, buffer, current_file),
    }
    diagnostics.notifications = captured_notifications
    print(("DISCOVERY: %s immediately after open: %s"):format(
      case.adapter, vim.inspect(diagnostics.discovery_at_open)
    ))

    -- Keep the snapshot before dispatch. The real <leader>tf mapping must wait
    -- for asynchronous open-buffer discovery rather than the test prewarming it.
    diagnostics.discovery_before_dispatch = capture_discovery(
      client, case.adapter, buffer, current_file
    )
    print(("DISCOVERY: %s before mapping: %s"):format(
      case.adapter, vim.inspect(diagnostics.discovery_before_dispatch)
    ))

    -- These are the adapter objects that Neotest's AdapterGroup and Client use.
    -- Wrapping the original require() module would miss these copied instances.
    adapter.build_spec = function(args)
      local spec = original_build_spec(args)
      local position = args.tree and args.tree:data() or nil
      diagnostics.run_spec = spec and {
        position = position and {
          id = position.id,
          name = position.name,
          path = position.path,
          type = position.type,
        } or nil,
        command = spec.command,
        cwd = spec.cwd,
        results_path = spec.context and spec.context.results_path or nil,
      } or nil
      return spec
    end
    adapter.results = function(spec, process_result, tree)
      diagnostics.process_result = {
        code = process_result and process_result.code or nil,
        signal = process_result and process_result.signal or nil,
        output = process_result and type(process_result.output) == "string"
          and process_result.output:sub(-4000) or nil,
      }
      local results = original_results(spec, process_result, tree)
      diagnostics.parsed_results = summarize_results(results)
      return results
    end

    local previous_position = select(1, neotest.run.get_last_run())
    diagnostics.notifications_before_dispatch = vim.deepcopy(captured_notifications)
    local notification_count_before_dispatch = #captured_notifications
    print(("STEP: running %s through the real <leader>tf mapping"):format(case.project))
    vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes(lhs, true, false, true), "xt", false)

    local selected_position, selected_args
    local dispatch_signal = vim.wait(30000, function()
      selected_position, selected_args = neotest.run.get_last_run()
      if selected_position ~= nil and selected_position ~= previous_position
          and selected_args ~= nil and selected_args.adapter ~= nil then
        diagnostics.dispatch_signal = "last_run_updated"
        return true
      end
      if has_notification(
          vim.log.levels.INFO,
          "No tests found",
          notification_count_before_dispatch + 1
        ) then
        diagnostics.dispatch_signal = "no_tests_found_info"
        return true
      end
      if has_notification(
          vim.log.levels.WARN,
          "Timed out waiting for Neotest discovery",
          notification_count_before_dispatch + 1
        ) then
        diagnostics.dispatch_signal = "discovery_timeout_warning"
        return true
      end
      return false
    end, 100)
    local dispatched = dispatch_signal and diagnostics.dispatch_signal == "last_run_updated"
    local adapter_id = dispatched and selected_args.adapter or nil

    local completed = false
    if dispatched then
      assert(type(adapter_id) == "string"
        and vim.startswith(adapter_id, case.adapter .. ":"),
        ("Mapping selected the wrong adapter for %s: %s"):format(
          case.project, vim.inspect(adapter_id)
        ))
      completed = vim.wait(120000, function()
        if #notifications_at_or_above(vim.log.levels.WARN) > 0 then
          return true
        end
        local counts = neotest.state.status_counts(adapter_id)
        return counts and counts.total == 2 and counts.running == 0
          and counts.passed + counts.failed + counts.skipped == counts.total
      end, 100)
    end

    local counts = adapter_id and neotest.state.status_counts(adapter_id) or nil
    local positions = adapter_id and neotest.state.positions(adapter_id) or nil
    diagnostics.selected_adapter = adapter_id
    diagnostics.selected_position = selected_position
    diagnostics.status_counts = counts
    diagnostics.discovery_after_dispatch = capture_discovery(
      client, case.adapter, buffer, current_file
    )
    print(("DISCOVERY: %s after dispatch: %s"):format(
      case.adapter, vim.inspect(diagnostics.discovery_after_dispatch)
    ))
    if dispatched and case.adapter == "neotest-mocha" then
      assert(adapter_id == diagnostics.discovery_after_dispatch.expected_adapter_id,
        ("Mapping selected an adapter different from the discovered Mocha tree: %s"):format(
          vim.inspect({
            selected_adapter = adapter_id,
            discovered_adapter = diagnostics.discovery_after_dispatch.expected_adapter_id,
          })
        ))
    end
    diagnostics.discovered_tree = summarize_positions(positions)
    diagnostics.notifications = captured_notifications
    diagnostics.warning_or_error_notifications = notifications_at_or_above(vim.log.levels.WARN)
    diagnostics.dispatch_signal = diagnostics.dispatch_signal or "timeout"

    adapter.build_spec = original_build_spec
    adapter.results = original_results

    print(("DISPATCH: project=%s signal=%s selected_adapter=%s selected_position=%s"):format(
      case.project,
      diagnostics.dispatch_signal,
      tostring(diagnostics.selected_adapter),
      tostring(diagnostics.selected_position)
    ))
    print(("NOTIFICATIONS: %s"):format(vim.inspect(diagnostics.notifications)))
    print(("RESULTS: status_counts=%s parsed=%s process=%s"):format(
      vim.inspect(diagnostics.status_counts),
      vim.inspect(diagnostics.parsed_results),
      vim.inspect(diagnostics.process_result)
    ))

    assert(dispatched,
      ("%s was not dispatched by the actual file mapping: %s"):format(
        case.adapter, vim.inspect(diagnostics)
      ))
    if case.adapter == "neotest-jest" then
      local expected_config = "--config=" .. project .. "/jest.config.js"
      assert(vim.tbl_contains(diagnostics.run_spec and diagnostics.run_spec.command or {},
          expected_config),
        "Jest did not use the project-local config " .. expected_config .. ": "
          .. vim.inspect(diagnostics.run_spec))
    end

    assert(completed and #diagnostics.warning_or_error_notifications == 0
      and counts and counts.total == 2 and counts.running == 0
      and counts.passed == 1 and counts.failed == 1,
      ("%s did not return one pass and one failure: %s"):format(
        case.adapter, vim.inspect(diagnostics)
      ))
    print(("PASS: %s ran 2 real tests (passed=%d, failed=%d)"):format(
      case.adapter, counts.passed, counts.failed
    ))
  end

  assert(package.loaded["dap"] == nil, "ordinary test execution loaded nvim-dap")
  assert(package.loaded["dapui"] == nil, "ordinary test execution loaded DAP UI")
  assert(package.loaded["mason-nvim-dap"] == nil,
    "ordinary test execution loaded Mason DAP")
  print("PASS: Jest/Mocha testing leaves the DAP stack unloaded")
end, debug.traceback)

vim.notify = original_notify
if not ok then
  error(failure)
end
