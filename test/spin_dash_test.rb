# frozen_string_literal: true

require "spin_dash"
require "spin_dash/jobs"
require "spin_dash/kick"

class Host < Road
  mount "/ops", SpinDash::App
end

def visit(header = "")
  Host.serve("GET", "/ops", "", header, "", +"")
end

response = visit
raise "expected 503 before setup" unless response.start_with?("HTTP/1.1 503")
raise "missing no-store" unless response.include?("cache-control: no-store")

db = Spinoff.sqlite(":memory:")
SpinJobs.install(db)
queue = SpinJobs::Queue.new(db)
queue.enqueue("confirm-1", "confirm", "{}")
adapter = SpinDash::Jobs.new(queue)

begin
  SpinDash.setup(adapter)
  raise "expected ArgumentError for missing login"
rescue ArgumentError => error
  raise unless error.message == "SpinDash requires a login check"
end

operator = "ada"
SpinDash.setup(adapter) { Host.header("x-operator") == operator }

response = visit
raise "expected 403 for anonymous request" unless response.start_with?("HTTP/1.1 403")
raise "refused request exposed counts" if response.include?("Waiting:")
raise "missing no-store" unless response.include?("cache-control: no-store")

response = visit("X-Operator: ada")
raise "expected 200 for operator" unless response.start_with?("HTTP/1.1 200")
raise "missing queue count" unless response.include?("<p>Waiting: 1</p>")
raise "missing no-store" unless response.include?("cache-control: no-store")

puts "Mounted dashboard authorization and SQLite count passed"

raise "expected done list and notes" unless adapter.list_done? && adapter.dismiss_note?
raise "partial integer id accepted" if adapter.info("1oops") || adapter.retry_failed("1oops")
raise "out-of-range integer id accepted" if adapter.info("9223372036854775808")

job = queue.claim(10_000)
queue.record_failure(job, "private exception marker", permanent: true)
id = job.id.to_s
record = adapter.list("failed").fetch(0)
raise "expected shared job record" unless record.id == id && record.key == "confirm-1" && record.state == "failed"
raise "unexpected job detail" unless adapter.info(id).attempts == 1
raise "expected retry" unless adapter.retry_failed(id)
raise "retried a pending job" if adapter.retry_failed(id)
job = queue.claim(10_000)
queue.record_failure(job, "private exception marker", permanent: true)
raise "expected dismiss" unless adapter.dismiss(id, "verified")
raise "expected done job" unless adapter.list("done").fetch(0).id == id
raise "note was not stored" unless db.single_value("SELECT last_error FROM spin_jobs WHERE id = ?", [job.id]) == "verified"

provider_calls = 0
provider = SpinDash::Jobs.new do
  provider_calls += 1
  queue
end
raise "provider resolved at boot" unless provider_calls == 0
raise "provider queue did not resolve" unless provider.counts.fetch("done", 0) == 1 && provider_calls == 1

db.close
puts "SpinJobs inspections, transitions, and deferred connection passed"

redis = SpinKick.connect(ARGV.fetch(0))
kick = SpinKick::Queue.new(redis, namespace: "spin_dash_#{ARGV.fetch(1)}")
kick_adapter = SpinDash::Kick.new(kick)
raise "Redis capabilities incorrect" if kick_adapter.list_done? || kick_adapter.dismiss_note?
kick_id = kick.enqueue("kick-1", "send", "private payload marker")
kick_job = kick.claim(10_000)
kick.record_failure(kick_job, "private exception marker", permanent: true)
record = kick_adapter.list("failed").fetch(0)
raise "unexpected Redis job detail" unless record.id == kick_id && kick_adapter.info(kick_id).handler == "send"
raise "expected Redis retry" unless kick_adapter.retry_failed(kick_id)
raise "retried a pending Redis job" if kick_adapter.retry_failed(kick_id)
kick_job = kick.claim(10_000)
kick.record_failure(kick_job, "private exception marker", permanent: true)
raise "expected Redis dismiss" unless kick_adapter.dismiss(kick_id, "")
raise "expected done tally without jobs" unless kick_adapter.counts.fetch("done", 0) == 1 && kick_adapter.list("done").empty?
raise "dismissed Redis job is still visible" if kick_adapter.info(kick_id)
redis.close
puts "SpinKick inspections, transitions, and finished tally passed"
