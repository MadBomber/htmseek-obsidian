# frozen_string_literal: true

require "webmock/minitest"
require_relative "obsidian_case"
require "htmseek/contracts" # of the application: its lib folder is where Ruby looks, see README.md
require_relative "../lib/htmseek-obsidian"

# A source of the test's own vault
module VaultSourceCase
  SETTINGS = File.join(__dir__, "../config/settings.yml")

  def self.included(test) = test.include(VaultCase)

  # @return [String] a folder that Obsidian has opened
  def vault_at(path = dir) = path.tap { FileUtils.mkdir_p(File.join(it, ".obsidian")) }

  # @param settings [Hash] of the source, beside what the file of settings says
  def source_of(where = vault_at, **settings)
    defaults = Htmseek::Section.load(SETTINGS).keys.to_h { [ it.key, it.default ] }
    attached = Htmseek::Attached.new(id: 1, name: "Vault", where:, settings: defaults.merge(settings.transform_keys(&:to_s)))
    Htmseek::Obsidian::Source.new(attached)
  end

  # @return [Htmseek::Document] of the note of that key
  def document(key, source = source_of) = source.fetch(source.list.entries.find { it.key == key } || Htmseek::Entry.new(key:))
end
