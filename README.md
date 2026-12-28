# SpinDash

SpinDash is a job dashboard for Road apps on CRuby and native Spinel. It shows queue counts and up to 50 jobs per state. Operators can inspect jobs and retry or dismiss failures.

Add `spin-dash` and the queue gem you use to the app’s Gemfile. Call `SpinDash.setup` at boot with an authorization block that returns `true` for operators. The host owns login and sessions. Road sessions are required for retry and dismiss, and SpinDash checks the CSRF token on both actions.

## SpinJobs

```ruby
require "road/session"
require "spin_dash/jobs"

class App < Road
  sessions secret: ENV.fetch("SESSION_SECRET")
  # JOBS is the app's SpinJobs::Queue.
  SpinDash.setup(SpinDash::Jobs.new(JOBS)) { session["role"] == "admin" }
  mount "/ops", SpinDash::App
end
```

SpinJobs keeps finished records until pruning and stores optional dismiss notes.

## SpinKick

```ruby
require "road/session"
require "spin_dash/kick"

class App < Road
  sessions secret: ENV.fetch("SESSION_SECRET")
  # KICK is the app's SpinKick::Queue, using the same namespace as its workers.
  SpinDash.setup(SpinDash::Kick.new(KICK)) { session["role"] == "admin" }
  mount "/staff/tools/jobs", SpinDash::App
end
```

SpinKick keeps a finished count. Its dashboard has no finished list or dismiss note field.

With multiple threads or worker processes, pass a provider such as `SpinDash::Jobs.new { AppJobs.for_current_worker }`. The provider runs on the requesting thread and returns the queue for that thread and process. The host opens and closes its connections.

For native builds, give Road both gems as require roots:

```sh
bundle exec road build server.rb -o build/app --gem spin-dash --gem spin-jobs
```

For Redis, pass `--gem spin-dash --gem spin-kick`.

## Not yet supported

- Job payloads, full error messages, and pagination beyond the first 50 jobs.
- Live updates, metrics history, schedules, bulk actions, or creating and editing jobs.
