# Line coverage of the engine's code (COVERAGE=1). bin/rails loads it before the app, so the
# engine's lib/ counts from its first line; test_helper.rb loads it too (once) for a lone
# test file run with ruby -Itest.
if ENV["COVERAGE"]
  require "simplecov"
  SimpleCov.start do
    root File.expand_path("..", __dir__)
    coverage_dir ENV.fetch("COVERAGE_DIR", "coverage")
    skip %w[/test/ /Rakefile]
    # And what loads from config/, db/ and lib/ (routes, rake tasks, migrations), as track_files had it
    cover "{app,lib}/**/*.rb", %r{\A(?:config|db|lib)/}
  end
end
