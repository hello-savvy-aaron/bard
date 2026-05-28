This is exactly what you were looking for. I can see it clearly now. Take request ID f7e282b19b217e6c8a49b992dcaffb06 — here's what's happening:

This IS the multi-line problem, proven

Each of these is arriving as a separate log entry in Coralogix:

[f7e282b19b217e6c8a49b992dcaffb06] app/controllers/concerns/gvl_stall_timer.rb:9:in `time_gvl_stall'
[f7e282b19b217e6c8a49b992dcaffb06] app/controllers/products/grids_controller.rb:11:in `show'
These are individual stack frame lines from a single Rails exception. In reality they belong to one error event that would look like this on the server:

[f7e282b19b217e6c8a49b992dcaffb06] ActionView::Template::Error (some error message):
  app/controllers/products/grids_controller.rb:11:in `show'
  app/controllers/concerns/gvl_stall_timer.rb:9:in `time_gvl_stall'
  ... 40+ more frames
What you see in Coralogix: 40+ individual log entries, each with no context about what the exception was or where it started — just a file path and line number floating in isolation.

What you can't do without merging: Search for the exception message and find the stack. You'd have to manually correlate by request ID, timestamp, and pod across dozens of separate records.

The key pattern

Every ue log line follows the foreman format:

HH:MM:SS web.1   | [request_id] <content>
The first line of a Rails error block is always the exception line — it does NOT start with a file path. It looks like:

10:59:26 web.1   | [req_id] SomeError (message):
The continuation lines (stack frames) all match:

10:59:26 web.1   | [req_id] app/...rb:N:in `method'
10:59:26 web.1   | [req_id] /usr/local/bundle/...rb:N:in `method'
So the firstEntryRegex for ue would exclude lines whose content (after the foreman prefix + request ID) starts with a file path. Something like:

firstEntryRegex: "^\\d{2}:\\d{2}:\\d{2} web\\.\\d+\\s+\\|\\s+\\[[a-f0-9]+\\]\\s+(?!app/|/usr/|/var/)"
This tells OTEL: "a new log entry starts when the line is NOT a stack frame." All the app/ and /usr/local/bundle/ lines get merged up into the preceding exception line.

Want me to now look up a specific request ID to count how many fragmented lines exist for one exception, then draft the exact multilineConfigs entry for the production values.yaml?