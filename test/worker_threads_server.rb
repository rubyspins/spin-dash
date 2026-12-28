# frozen_string_literal: true

require "road/threads"
require "spin_dash/jobs"

ALPHA_READY = Queue.new
BETA_READY = Queue.new

class WorkerApp < Road
  mount "/ops", SpinDash::App

  after do
    db = Thread.current[:dashboard_test_connection]
    if db
      db.close
      Thread.current[:dashboard_test_connection] = nil
    end
  end
end

provider = SpinDash::Jobs.new do
  raise "provider ran outside a Road worker" unless Thread.current[:road_pool_worker]

  fixture = WorkerApp.header("x-fixture")
  db = Spinoff.sqlite(":memory:")
  Thread.current[:dashboard_test_connection] = db
  SpinJobs.install(db)
  queue = SpinJobs::Queue.new(db)
  queue.enqueue("worker-#{fixture}", "inspect", "{}")

  # Both providers hold their own open connection before either can return.
  if fixture == "alpha"
    ALPHA_READY << true
    raise "beta provider did not overlap" unless BETA_READY.pop(timeout: 10)
  else
    BETA_READY << true
    raise "alpha provider did not overlap" unless ALPHA_READY.pop(timeout: 10)
  end
  raise "request context crossed workers" unless WorkerApp.header("x-fixture") == fixture

  WorkerApp.set_header("x-fixture-worker", Road.thread_id.to_s)
  queue
end

SpinDash.setup(provider) { WorkerApp.header("x-operator") == "allowed" }
Road::Server.from_env(WorkerApp.handler).run
