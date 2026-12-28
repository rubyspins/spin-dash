# SpinDash

SpinDash is a job queue dashboard you mount inside a Road app. The host supplies the authorization check.

```ruby
require "spin_dash"
require "spin_dash/jobs"

class App < Road
  SpinDash.setup(SpinDash::Jobs.new(JOBS)) { App.current_user_admin? }
  mount "/ops", SpinDash::App
end
```

This prototype shows the waiting count for SpinJobs. The host owns the queue connection. Use it from the thread that opened it.

Use `SpinDash::Jobs.new { ... }` when the host serves several threads. Return the queue for the calling thread from your connection pool. The same option is available on `SpinDash::Kick`, loaded with `require "spin_dash/kick"`. SpinKick keeps a finished count and drops finished job records and dismiss notes.
