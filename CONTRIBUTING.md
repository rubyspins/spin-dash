# Contributing

Install Ruby 3.4 or later, PostgreSQL (including libpq and pg_config), Redis, the Gemfile dependencies, and Road’s pinned Spinel. Run `bundle exec bin/verify` with that Spinel on PATH or set `SPINEL_ROOT` to its checkout.

Run `bin/lint` and `bin/strict` before opening a PR. Install shellcheck and actionlint to check the scripts and workflows.

The HTTP checks run on CRuby and the native executable against SQLite and disposable PostgreSQL and Redis servers. Set `PG_BINDIR` if `pg_config --bindir` points to a client-only installation.

The worker check sends overlapping HTTP requests to two Road workers on each runtime and verifies that each worker gets its own queue connection.
