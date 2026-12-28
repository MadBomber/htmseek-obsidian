# frozen_string_literal: true

module Htmseek
  module Obsidian
    # What the front matter of a note says, for the facets. Its values are
    # anybody's: each is a short text, a number or a date, and there are few
    #
    # title, date, created - or nil
    # properties           - such as "status: draft", of the keys that are asked for
    class Head < Data.define(:title, :date, :created, :authors, :aliases, :properties)
      PROPERTIES = %w[status type category project].freeze
      LONGEST    = 200 # characters of a value
      MOST       = 20  # values of one key
      MOST_KEYS  = 20  # keys that a setting may add

      # @param meta [Hash] of front matter, keys in lower case
      # @param properties [Array<String>] the keys that become properties
      # @return [Head]
      def self.of(meta, properties:)
        created = Files::Note.day(meta["created"])
        new(title: values(meta["title"]).first, date: Files::Note.day(meta["date"]) || created, created:,
            authors: values(meta.values_at("author", "authors")), aliases: values(meta.values_at("aliases", "alias")),
            properties: properties_of(meta, properties))
      end

      # @param typed [String] of a setting, keys with commas between them
      # @return [Array<String>] the fixed keys, and those
      def self.keys(typed)
        more = typed.to_s.downcase.split(",").map(&:strip).reject(&:empty?).uniq - PROPERTIES
        PROPERTIES + more.first(MOST_KEYS)
      end

      # @param value [Object] one value of a head, or a list
      # @return [Array<String>] without the signs of links
      def self.values(value)
        Files::Note.texts(value).first(MOST).map { short(Readable.plain(it[0, LONGEST * 2])) }.reject(&:empty?).uniq
      end

      # @return [String]
      def self.short(text) = text.gsub(/\s+/, " ").strip[0, LONGEST].to_s

      # @return [Array<String>]
      def self.properties_of(meta, keys)
        keys.flat_map do |key|
          said = [ meta[key] ].flatten(1).map { [ true, false ].include?(it) ? it.to_s : it }
          values(said).map { short("#{key}: #{it}") }
        end
      end
    end
  end
end
