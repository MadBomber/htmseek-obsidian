# frozen_string_literal: true

# The files are read by what the files plugin reads them with: its library, by its name. The
# registration says that it is needed (lib/htmseek-obsidian.rb)
require "htmseek/files"
require_relative "obsidian/version"

module Htmseek
  # An Obsidian vault: notes in Markdown that lead to each other by wikilinks,
  # with #tags and front matter. What is here reads a vault and needs nothing of
  # the core
  module Obsidian
  end
end

require_relative "obsidian/mask"
require_relative "obsidian/reference"
require_relative "obsidian/index"
require_relative "obsidian/tags"
require_relative "obsidian/readable"
require_relative "obsidian/head"
require_relative "obsidian/page"
require_relative "obsidian/vault"
