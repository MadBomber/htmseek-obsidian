# frozen_string_literal: true

module Htmseek
  module Obsidian
    FACETS = [
      Facet.new(key: "folder", label: "Folder", type: :text, narrow: true),
      Facet.new(key: "authors", label: "Authors", type: :list, narrow: true, read: ->(document) { document.people.map(&:name) }),
      Facet.new(key: "property", label: "Property", type: :list, narrow: true),
      Facet.new(key: "aliases", label: "Also called", type: :list),
      Facet.new(key: "created", label: "Created", type: :date)
    ].freeze

    # The #tags of the notes and the tags of their properties, as they are written
    TAGS = Vocabulary.new(name: "obsidian_tags", title: "Obsidian tags", item: "tag", prefix: "obsidian", open: true)

    # A vault on the server, listed whole at every reading
    class Source < Htmseek::Source
      HINT = "The full path of a vault on the server, such as /home/me/vault: the folder that holds .obsidian. " \
             "Whether it is there is seen when it is read."
      NO_VAULT = "This folder is no Obsidian vault: it has no .obsidian folder. Give the folder that Obsidian opens."
      FIVE_MINUTES = Rational(1, 12) # of an hour
      MOST_HELD = 10 # folders that are named as in doubt
      NONE = "none"  # what the setting of further properties says when there are none
      SETTINGS = File.expand_path("../../../config/settings.yml", __dir__)

      def self.about
        SourceInfo.new(kind: "obsidian", title: "Obsidian vault", description: "The notes of an Obsidian vault on the server, with their links, tags and properties",
                       noun: "vaults", where_label: "Vault", where_hint: HINT, key_scope: :source,
                       when_changed: "replace", when_deleted: "forget", every: 1, shortest: FIVE_MINUTES,
                       format: :markdown, limit_setting: "limit", text: "note")
      end

      def self.check(where) = Files::Place.problems(where)

      def self.place(where) = Files::Place.tidy(where)

      # @return [Htmseek::Listing]
      # @raise [Htmseek::Unavailable] when the folder cannot be read or is no vault
      def list
        raise Unavailable, NO_VAULT unless vault.vault?

        listing = vault.listing
        held = listing.held.first(MOST_HELD).map { |folder| Entry.new(key: folder.key, doubt: folder.reason) }
        Listing.new(entries: held + listing.files.map { Entry.new(key: it.key, stamp: it.stamp, doubt: it.doubt) }, complete: listing.complete)
      rescue Files::NoFolder => e
        raise Unavailable, e.message
      end

      # @param entry [Htmseek::Entry]
      # @return [Htmseek::Document]
      # @raise [Htmseek::Gone, Htmseek::Skip, Htmseek::Unavailable]
      def fetch(entry)
        doubt = entry.doubt
        raise Files::Unreadable, doubt if doubt

        key = entry.key
        Source.document(key, vault.read(key))
      rescue Files::Missing => e
        raise Gone, e.message
      rescue Files::Nothing => e
        raise Skip.new(e.message, keep: !e.is_a?(Files::Empty))
      rescue Files::NoFolder => e
        raise Unavailable, e.message
      end

      # @param key [String]
      # @param page [Page]
      # @return [Htmseek::Document]
      def self.document(key, page)
        Document.new(title: page.title, text: page.text, date: page.date, facets: facets(key, page),
                     people: page.authors.map { Person.new(name: it) },
                     terms: page.tags.map { Term.new(vocabulary: TAGS.name, code: it, name: it) },
                     links: page.links.map { Link.new(to: it.to, kind: it.kind) },
                     details: { "path" => Files::Decoding.shown(key) })
      end

      # @return [Hash] only what the note has
      def self.facets(key, page)
        folder = File.dirname(key)
        { "folder" => (Files::Decoding.line(folder, Files::Note::LONGEST) unless folder == "."),
          "property" => page.properties, "aliases" => page.aliases, "created" => page.created }.reject { |_, value| value.nil? || value == [] }
      end

      # @param typed [String] of the setting
      # @return [String] the keys that it adds
      def self.properties(typed) = typed.to_s.strip.casecmp?(NONE) ? "" : typed.to_s

      private

      def vault
        @vault ||= Vault.new(attached.where, templates: setting("templates"), properties: Source.properties(setting("properties")),
                             largest: setting("largest_mb") * 1024 * 1024, pdftotext:)
      end

      def pdftotext = Files::Pdftotext.new

      def setting(key) = attached.settings.fetch(key) { Section.load(SETTINGS).setting(key).default }
    end
  end
end
