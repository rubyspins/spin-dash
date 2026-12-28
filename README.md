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
