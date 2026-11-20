-- Run the generated installation snippet with fake Hammerspoon APIs.
return function(sourcePath)
  local tasks = {}
  local focusedApps = {}
  local frontApp = "Other"
  local autoFocus = false
  local menu
  local watcher
  local poll

  local hs = {
    menubar = {new = function()
      menu = {
        setTitle = function() end,
        setTooltip = function() end,
        setMenu = function(self, fn) self.buildMenu = fn end
      }
      return menu
    end},
    styledtext = {new = function(text) return text end},
    settings = {
      get = function() return autoFocus end,
      set = function(key, value) autoFocus = value end
    },
    application = {
      launchOrFocus = function(app) table.insert(focusedApps, app) end,
      frontmostApplication = function() return {name = function() return frontApp end} end,
      watcher = {
        activated = 1,
        new = function(fn)
          watcher = fn
          return {start = function() end}
        end
      }
    },
    timer = {
      doEvery = function(interval, fn)
        if interval == 5 then poll = fn end
        return {stop = function() end}
      end,
      doAfter = function(interval, fn) fn() end
    },
    task = {new = function(path, callback, args)
      local task = {callback = callback, args = args}
      function task:start()
        table.insert(tasks, self)
        return self
      end
      return task
    end}
  }

  local env = {hs = hs, os = os, next = next, print = function() end}
  assert(loadfile(sourcePath, "t", env))()

  local function finish(task, code, output)
    task.callback(code, output or "", code == 2 and "query failed" or "")
  end

  assert(#tasks == 2, "start one poll per app")
  poll()
  assert(#tasks == 2, "overlapping polls must be skipped")
  finish(tasks[1], 1, "none")
  finish(tasks[2], 0, "tab-one\ntab-two\n")
  assert(env.hasUnread, "Ghostty alerts must show the indicator")

  frontApp = "iTerm2"
  watcher("iTerm2", 1)
  assert(env.hasUnread, "iTerm activation must not clear Ghostty alerts")
  frontApp = "Ghostty"
  poll()
  finish(tasks[3], 1, "none")
  finish(tasks[4], 0, "tab-one\ntab-two\n")
  assert(env.hasUnread, "Ghostty activation alone must not clear other tabs")

  autoFocus = true
  poll()
  finish(tasks[5], 1, "none")
  finish(tasks[6], 0, "tab-one\ntab-two\n")
  assert(#tasks == 6, "unchanged alerts must not trigger auto-focus")

  poll()
  finish(tasks[7], 1, "none")
  finish(tasks[8], 0, "tab-two\n")
  assert(#tasks == 8, "removing an alert must not trigger auto-focus")
  assert(env.hasUnread, "acknowledging one tab must preserve another alert")

  poll()
  finish(tasks[9], 1, "none")
  finish(tasks[10], 0, "tab-two\ntab-three\n")
  assert(#tasks == 11 and tasks[11].args[3] == "--focus", "new alert must focus Ghostty")
  finish(tasks[11], 0)

  poll()
  finish(tasks[12], 1, "none")
  finish(tasks[13], 2)
  assert(env.hasUnread and env.ghosttyTabs["tab-three"], "failed queries must preserve known alerts")
  menu.buildMenu()
  assert(#tasks == 14 and tasks[14].args[3] == "--focus", "menu must target Ghostty")
  finish(tasks[14], 2)
  assert(focusedApps[#focusedApps] == "Ghostty", "failed focus must fall back to the app")

  poll()
  finish(tasks[15], 1, "none")
  finish(tasks[16], 1, "none")
  assert(not env.hasUnread, "cleared bells must hide the indicator")
  menu.buildMenu()
  assert(focusedApps[#focusedApps] == "iTerm", "retain the existing iTerm menu fallback")

  frontApp = "Other"
  poll()
  finish(tasks[17], 0, "1")
  finish(tasks[18], 1, "none")
  assert(env.hasUnread, "retain iTerm badge detection")
  frontApp = "iTerm2"
  watcher("iTerm2", 1)
  assert(not env.hasUnread, "retain iTerm activation clearing")
  return "PASS: Lua polling, transitions, focus, errors, and iTerm regression checks"
end
