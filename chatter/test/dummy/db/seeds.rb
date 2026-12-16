# The dummy's default seed set (db/seeds/default, Partitia::Support::Seeds): re-runnable
Partitia::Support::Seeds.load(Rails.root.join("db/seeds/default")).lines.each { |line| puts line }
