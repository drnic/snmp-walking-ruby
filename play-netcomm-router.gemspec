# frozen_string_literal: true

require_relative "lib/play/netcomm/router/version"

Gem::Specification.new do |spec|
  spec.name = "play-netcomm-router"
  spec.version = Play::Netcomm::Router::VERSION
  spec.authors = ["Dr Nic Williams"]
  spec.email = ["drnicwilliams@gmail.com"]

  spec.summary = "CLI tool to monitor NetComm Wireless routers using SNMP"
  spec.description = "A simple CLI tool for monitoring NetComm Wireless NF10WV routers via SNMP protocol"
  spec.homepage = "https://github.com/drnic/play-netcomm-router"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.2.0"

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = "https://github.com/drnic/play-netcomm-router"
  spec.metadata["changelog_uri"] = "https://github.com/drnic/play-netcomm-router/blob/main/CHANGELOG.md"

  # Specify which files should be added to the gem when it is released.
  # The `git ls-files -z` loads the files in the RubyGem that have been added into git.
  gemspec = File.basename(__FILE__)
  spec.files = IO.popen(%w[git ls-files -z], chdir: __dir__, err: IO::NULL) do |ls|
    ls.readlines("\x0", chomp: true).reject do |f|
      (f == gemspec) ||
        f.start_with?(*%w[bin/ Gemfile .gitignore test/ .github/])
    end
  end
  spec.bindir = "exe"
  spec.executables = spec.files.grep(%r{\Aexe/}) { |f| File.basename(f) }
  spec.require_paths = ["lib"]

  # Dependencies
  spec.add_dependency "snmp", "~> 1.3"

  # For more information and examples about making a new gem, check out our
  # guide at: https://bundler.io/guides/creating_gem.html
end
