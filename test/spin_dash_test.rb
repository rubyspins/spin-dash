# frozen_string_literal: true

require "spin_dash"
require "spin_dash/jobs"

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

db.close
puts "Mounted dashboard authorization and SQLite count passed"
