# frozen_string_literal: true

module Htmseek
  module Obsidian
    # The #tags of a note, of its text and of its front matter
    module Tags
      # A "#" at the start or after a blank, then letters, digits, "_", "-", "/" and pictures
      INLINE  = /(?<!\S)#([\p{L}\p{M}\p{N}\p{So}\u200D\uFE0F_\/\-]+)/
      # What may hold a "#" that begins no tag
      LINKS   = Regexp.union(Reference::WIKI, Reference::MARKDOWN, /<[^<>\n]{0,1000}>/)
      NUMBER  = /\A[\p{N}\/]+\z/
      # Letters that do not come apart into a plain one and a mark
      PLAIN   = { "ß" => "ss", "ø" => "o", "æ" => "ae", "œ" => "oe", "đ" => "d", "ð" => "d", "þ" => "th", "ł" => "l", "ħ" => "h", "ı" => "i" }.freeze
      MOST    = 100 # tags of one note, each of no more than 100 characters

      module_function

      # @param masked [String] a text as Mask gives it
      # @return [Array<String>] without "#"
      def inline(masked) = masked.gsub(LINKS, " ").scan(INLINE).flatten.grep_v(NUMBER)

      # @param meta [Hash] of front matter, keys in lower case
      # @return [Array<String>] of "tags" and "tag", a list or a text
      def of_head(meta) = Files::Note.tags_of(meta.values_at("tags", "tag")).grep_v(NUMBER)

      # @return [String, nil] the tag as it can be stored, its levels joined by ":"; what follows
      #   a level of which nothing remains is left out; nil: nothing remains
      def fold(name)
        path = name.split("/").reject(&:empty?).map { fold_level(it) }.take_while { _1 != "" }.join(":")
        path unless path.empty?
      end

      # @return [String] of a-z, 0-9 and "-"
      def fold_level(level)
        plain = level.unicode_normalize(:nfkd).gsub(/\p{Mn}/, "").downcase.gsub(Regexp.union(PLAIN.keys), PLAIN)
        plain.split(/[^a-z0-9]+/).reject(&:empty?).join("-")
      end

      # @param names [Array<String>]
      # @return [Array(Array<String>, Array<String>)] those that are kept, one for each stored path,
      #   and those of which nothing remains
      def sorted(names)
        folded = names.select { it.length <= MOST }.uniq.map { [ it, fold(it) ] }
        kept, left = folded.partition { |_, path| path }
        [ kept.uniq(&:last).first(MOST).map(&:first), left.first(MOST).map(&:first) ]
      end
    end
  end
end
