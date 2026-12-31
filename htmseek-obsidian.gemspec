# frozen_string_literal: true

require_relative "lib/htmseek/obsidian/version"

Gem::Specification.new do |spec|
  spec.name        = "htmseek-obsidian"
  spec.version     = Htmseek::Obsidian::VERSION
  spec.authors     = [ "Dewayne VanHoozer" ]
  spec.summary     = "Obsidian vaults as a source for HTMseek"
  spec.description = "A plugin for HTMseek, a Rails application on the HTM gem. It reads the notes of an Obsidian vault on the server " \
                     "into a collection: with the links between them, their tags and their properties. It is built on htmseek-files."
  spec.homepage    = "https://github.com/MadBomber/htmseek-obsidian"
  spec.license     = "MIT"

  # As the application. HTMseek is an application and no gem, so it is no dependency here: README.md says which
  # state of it this version is built against.
  spec.required_ruby_version = ">= 4.1"

  spec.metadata = {
    "source_code_uri"       => spec.homepage,
    "changelog_uri"         => "#{spec.homepage}/blob/main/CHANGELOG.md",
    "rubygems_mfa_required" => "true",
    "allowed_push_host"     => "https://rubygems.org"
  }

  # test/ is in it, with the vault that is no Ruby and its folders whose names begin with a dot: the application's
  # own tests of a vault in a collection use test/obsidian_case.rb, and the tests that go with the gem read test/vault
  spec.files = Dir.chdir(__dir__) do
    Dir.glob(%w[lib/**/*.rb config/**/*.yml test/**/* docs/manual.md README.md CHANGELOG.md LICENSE], File::FNM_DOTMATCH).select { File.file?(it) }
  end
  spec.require_paths = [ "lib" ]

  # The vault is read with its library, Htmseek::Files; the registration says the same to HTMseek (plugin.needs)
  spec.add_dependency "htmseek-files", ">= 0.1.0"
end
