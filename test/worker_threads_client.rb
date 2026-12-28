# frozen_string_literal: true

require "net/http"
require "socket"
require "tmpdir"

def get(port, headers)
  client = Net::HTTP.new("127.0.0.1", port, nil)
  client.open_timeout = 5
  client.read_timeout = 15
  client.max_retries = 0
  client.get("/ops?id=1", headers)
end

port = TCPServer.open("127.0.0.1", 0) { |socket| socket.addr[1] }
Dir.mktmpdir("spin-dash-workers") do |directory|
  log = File.join(directory, "server.log")
  env = { "BIND" => "127.0.0.1", "PORT" => port.to_s, "THREADS" => "2", "WORKERS" => "1" }
  pid = Process.spawn(env, *ARGV, out: log, err: [:child, :out])
  begin
    deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + 10
    loop do
      begin
        TCPSocket.open("127.0.0.1", port) {}
        break
      rescue Errno::ECONNREFUSED
        raise "worker server failed to start" if Process.clock_gettime(Process::CLOCK_MONOTONIC) >= deadline
        sleep 0.05
      end
    end

    denied = get(port, "x-fixture" => "denied")
    raise "refused request reached the queue provider" unless denied.code == "403" && !denied["x-fixture-worker"]

    fixtures = %w[alpha beta]
    clients = fixtures.map do |fixture|
      Thread.new { get(port, "x-operator" => "allowed", "x-fixture" => fixture) }
    end
    workers = clients.map(&:value).zip(fixtures).map do |response, fixture|
      raise "#{fixture} received HTTP #{response.code}" unless response.code == "200"
      raise "#{fixture} did not use its own queue" unless response.body.include?(">worker-#{fixture}</dd>")
      raise "#{fixture} response was cacheable" unless response["cache-control"] == "no-store"

      response["x-fixture-worker"] || raise("#{fixture} did not use a worker")
    end
    raise "requests did not use different workers" unless workers.uniq.size == fixtures.size
    puts "Concurrent Road workers used separate dashboard queue connections"
  rescue StandardError
    warn File.read(log)
    raise
  ensure
    Process.kill("TERM", pid)
    Process.wait(pid)
  end
end
