# frozen_string_literal: true

require "spin_dash"
require "spin_dash/jobs"
require "spin_dash/kick"
require "spinoff/postgres"

class Host < Road
  sessions secret: "dashboard test session secret, at least 32 bytes"
  mount "/ops", SpinDash::App
  mount "/staff/tools/jobs", SpinDash::App
end

class NoSessionHost < Road
  mount "/ops", SpinDash::App
end

ADMIN = "X-Operator: ada"
PRIVATE_PAYLOAD = "private-payload-marker"
PRIVATE_ERROR = "private-exception-marker"
UNSAFE_KEY = "<script>bad & key</script>"
UNSAFE_HANDLER = %q(<img src=x onerror="bad">)
QUEUES = ["pending", "running", "failed"]

def expect(condition, message)
  raise message unless condition
end

def request(method, path, query = "", head = "", body = "")
  raw = Host.serve(method, path, query, head, body, +"")
  expect(raw.include?("cache-control: no-store"), "missing no-store: #{method} #{path}?#{query}")
  expect(!raw.include?(PRIVATE_PAYLOAD) && !raw.include?(PRIVATE_ERROR), "private data in response")
  raw
end

def status(raw, code)
  expect(raw.start_with?("HTTP/1.1 #{code} "), "expected #{code}, got #{raw.lines.first}")
end

def field(raw, prefix)
  start = raw.index(prefix)
  expect(!start.nil?, "missing #{prefix}")
  raw[(start + prefix.length)..-1].split("\r\n").first
end

def credentials(detail)
  cookie = field(detail, "set-cookie: ").split(";").first
  token = field(detail, 'name="_csrf" value="').split('"').first
  expect(!cookie.empty? && !token.empty?, "missing CSRF credentials")
  [cookie, token]
end

def submit(path, cookie, values)
  head = "#{ADMIN}\r\nContent-Type: application/x-www-form-urlencoded"
  head += "\r\nCookie: #{cookie}" unless cookie.empty?
  request("POST", path, "", head, values)
end

def follow(path, response, cookie)
  target = field(response, "location: ")
  expect(target.start_with?("?state=failed&result="), "redirect lost the current mount")
  request("GET", path, target[1..-1], "#{ADMIN}\r\nCookie: #{cookie}")
end

def seed(queue)
  queue.enqueue(UNSAFE_KEY, UNSAFE_HANDLER, PRIVATE_PAYLOAD)
  job = queue.claim(10_000)
  queue.record_failure(job, PRIVATE_ERROR, permanent: true, kind: "RuntimeError")
  queue.enqueue("running-key", "run", "{}")
  queue.claim(10_000)
  queue.enqueue("waiting-key", "wait", "{}", run_at_ms: queue.clock.now_ms + 60_000)
  job.id.to_s
end

def check_dashboard(path, queue, id, has_done_rows)
  other_states = QUEUES + ["done"]
  other_states.each do |state|
    status(request("GET", path, "state=#{state}"), 403)
  end
  status(request("GET", path), 403)
  status(request("GET", path, "id=#{id}"), 403)
  status(request("HEAD", path, "id=#{id}"), 403)
  ["retry", "dismiss"].each do |action|
    denied = request("POST", path, "", "Content-Type: application/x-www-form-urlencoded", "operation=#{action}&id=#{id}")
    status(denied, 403)
    expect(denied.include?("Forbidden") && !denied.include?("CSRF"), "authorization did not run first")
  end

  overview = request("GET", path, "", ADMIN)
  status(overview, 200)
  expect(overview.include?("Job queues") && overview.include?("Waiting<strong>1"), "wrong waiting count")
  expect(overview.include?("href=\"?state=done\"") == has_done_rows, "wrong finished link")
  expect(overview.include?("Finished total") == !has_done_rows, "wrong finished label")

  QUEUES.each do |state|
    response = request("GET", path, "state=#{state}", ADMIN)
    status(response, 200)
    expect(response.include?("first 50 jobs"), "missing list limit")
  end
  status(request("GET", path, "state=done", ADMIN), has_done_rows ? 200 : 404)
  status(request("GET", path, "state=invalid", ADMIN), 404)
  status(request("GET", path, "id=99999", ADMIN), 404)

  listing = request("GET", path, "state=failed", ADMIN)
  expect(listing.include?("href=\"?id=#{id}\""), "missing job detail link")
  expect(listing.include?("&lt;script&gt;") && listing.include?("&lt;img"), "job listing did not escape fields")
  expect(!listing.include?(UNSAFE_KEY) && !listing.include?(UNSAFE_HANDLER), "raw job fields in list")
  detail = request("GET", path, "id=#{id}", ADMIN)
  status(detail, 200)
  expect(detail.include?("&lt;script&gt;") && detail.include?("&lt;img"), "detail did not escape fields")
  expect(!detail.include?(UNSAFE_KEY) && !detail.include?(UNSAFE_HANDLER), "raw job fields in detail")
  expect(detail.include?('name="note"') == has_done_rows, "wrong dismiss note capability")
  expect(detail.include?('method="post" action="?"'), "form lost mount prefix")
  cookie, token = credentials(detail)

  missing_session = NoSessionHost.serve("POST", "/ops", "", ADMIN, "", +"")
  status(missing_session, 403)
  status(submit(path, cookie, "operation=retry&id=#{id}"), 403)
  status(submit(path, cookie, "_csrf=wrong&operation=dismiss&id=#{id}"), 403)
  expect(queue.info(has_done_rows ? id.to_i : id).state == "failed", "invalid CSRF mutated the queue")

  retry_fields = "_csrf=#{token}&operation=retry&id=#{id}"
  retried = submit(path, cookie, retry_fields)
  status(retried, 303)
  expect(follow(path, retried, cookie).include?("Job queued for retry."), "missing retry feedback")
  stale_retry = submit(path, cookie, retry_fields)
  status(stale_retry, 303)
  expect(follow(path, stale_retry, cookie).include?("no longer failed"), "missing stale retry feedback")

  job = queue.claim(10_000)
  expect(job.id.to_s == id, "wrong job returned for retry")
  queue.record_failure(job, PRIVATE_ERROR, permanent: true, kind: "RuntimeError")
  dismiss_fields = "_csrf=#{token}&operation=dismiss&id=#{id}&note=verified"
  dismissed = submit(path, cookie, dismiss_fields)
  status(dismissed, 303)
  expect(follow(path, dismissed, cookie).include?("Job dismissed."), "missing dismiss feedback")
  stale_dismiss = submit(path, cookie, dismiss_fields)
  status(stale_dismiss, 303)
  expect(follow(path, stale_dismiss, cookie).include?("no longer failed"), "missing stale dismiss feedback")

  status(request("GET", path, "id=#{id}", ADMIN), has_done_rows ? 200 : 404)
  status(request("HEAD", path, "", ADMIN), 200)
end

status(request("GET", "/ops"), 503)
status(request("HEAD", "/staff/tools/jobs", "state=failed"), 503)
status(request("POST", "/ops"), 503)
puts "Unconfigured dashboard fails closed on every method"

def check_spin_jobs(db, backend)
  SpinJobs.install(db)
  jobs = SpinJobs::Queue.new(db)
  jobs_adapter = SpinDash::Jobs.new(jobs)
  begin
    SpinDash.setup(jobs_adapter)
    raise "expected ArgumentError for missing login"
  rescue ArgumentError => error
    expect(error.message == "SpinDash requires a login check", "wrong setup error")
  end

  jobs_id = seed(jobs)
  calls = 0
  jobs_provider = SpinDash::Jobs.new do
    calls += 1
    jobs
  end
  SpinDash.setup(jobs_provider) { Host.header("x-operator") == "ada" }
  expect(calls == 0, "provider reached at boot")
  status(request("GET", "/ops", "", "X-Operator: guest"), 403)
  expect(calls == 0, "refusal accessed queue")
  expect(!jobs_provider.info("1oops") && !jobs_provider.retry_failed("1oops"), "partial integer id accepted")
  expect(!jobs_provider.info("9223372036854775808"), "out-of-range integer id accepted")
  expect(calls == 0, "invalid id accessed queue")
  check_dashboard("/ops", jobs, jobs_id, true)
  expect(jobs_provider.list("done").first.id == jobs_id, "finished job was not retained")
  expect(db.single_value("SELECT last_error FROM spin_jobs WHERE id = ?", [jobs_id.to_i]) == "verified", "dismiss note was not stored")

  51.times do |i|
    jobs.enqueue("extra-#{i}", "wait", "{}", run_at_ms: jobs.clock.now_ms + 60_000)
  end
  expect(jobs_provider.list("pending").size == 50, "list exceeded the limit")
  response = request("GET", "/staff/tools/jobs", "state=pending", ADMIN)
  status(response, 200)
  expect(response.scan('href="?id=').length == 50, "list did not render exactly 50 jobs")
  db.close
  puts "SpinJobs #{backend} HTTP, escaping, CSRF, state changes, and list limit passed"
end

check_spin_jobs(Spinoff.sqlite(":memory:"), "SQLite")
check_spin_jobs(Spinoff.postgres(ARGV.fetch(2)), "PostgreSQL")

redis = SpinKick.connect(ARGV.fetch(0))
kick = SpinKick::Queue.new(redis, namespace: "spin_dash_#{ARGV.fetch(1)}")
kick_id = seed(kick)
kick_adapter = SpinDash::Kick.new(kick)
SpinDash.setup(kick_adapter) { Host.header("x-operator") == "ada" }
check_dashboard("/staff/tools/jobs", kick, kick_id, false)
expect(kick_adapter.counts.fetch("done", 0) == 1, "missing finished tally")
expect(kick_adapter.list("done").empty?, "unexpected Redis finished rows")
expect(!kick_adapter.info(kick_id), "dismissed Redis job is still visible")
redis.close
puts "SpinKick nested mount, HTTP, capabilities, CSRF, and state changes passed"
