# frozen_string_literal: true

require_relative "htmseek/obsidian"
require_relative "htmseek/obsidian/source"

Htmseek.register "htmseek-obsidian", title: "Obsidian", role: "The notes of an Obsidian vault on the server, with their links, tags and properties" do |plugin|
  plugin.needs        "files"
  plugin.source       Htmseek::Obsidian::Source
  plugin.facets       *Htmseek::Obsidian::FACETS
  plugin.vocabularies Htmseek::Obsidian::TAGS
  plugin.settings     Pathname(__dir__).join("../config/settings.yml").expand_path
end
