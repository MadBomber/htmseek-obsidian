# frozen_string_literal: true

require_relative "source_case"

# What every source promises
class ObsidianSourceContractTest < Minitest::Test
  include Htmseek::Contracts::Source
  include VaultSourceCase

  def setup
    write("Ferns.md", "---\nauthor: Ann Lee\ncreated: 2026-01-02\ntags: [shade]\nstatus: growing\naliases: [Farne]\n---\nFerns like shade, see [[Slugs]]. #garden/beds\n")
    write("garden/Slugs.md", "Slugs eat hostas, not [[Ferns]].\n")
  end

  def source       = source_of
  def bad_where    = "vault/here"
  def edit!        = write("Ferns.md", "Ferns like rain, and much of it.\n")
  def vanish!      = File.delete(File.join(dir, "garden/Slugs.md"))
  def facets       = Htmseek::Obsidian::FACETS
  def vocabularies = [ Htmseek::Obsidian::TAGS ]

  # The vault is removed, and the source still names it
  def down!
    @where = dir
    FileUtils.remove_entry(dir)
    @dir = nil
  end

  def source_of(where = @where || vault_at, **) = super
end

class ObsidianFacetsContractTest < Minitest::Test
  include Htmseek::Contracts::Facets

  def facets = Htmseek::Obsidian::FACETS

  def documents
    [ Htmseek::Document.new(title: "A", text: "a", people: [ Htmseek::Person.new(name: "Ann Lee") ],
                            facets: { "folder" => "garden", "property" => [ "status: draft" ], "aliases" => [ "B" ], "created" => Date.new(2026, 1, 2) }) ]
  end
end

class ObsidianSettingsContractTest < Minitest::Test
  include Htmseek::Contracts::Settings

  def settings_file = Pathname(VaultSourceCase::SETTINGS)
end
