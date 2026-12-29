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
      MOST    = 100 # tags of one note, each of no more than 100 characters

      module_function

      # @param masked [String] a text as Mask gives it
      # @return [Array<String>] without "#"
      def inline(masked) = masked.gsub(LINKS, " ").scan(INLINE).flatten.grep_v(NUMBER)

      # @param meta [Hash] of front matter, keys in lower case
      # @return [Array<String>] of "tags" and "tag", a list or a text
      def of_head(meta) = Files::Note.tags_of(meta.values_at("tags", "tag")).grep_v(NUMBER)

      # The core makes one tag of large and small letters; the first way of writing is given
      #
      # @param names [Array<String>]
      # @return [Array<String>] each once, as first written
      def kept(names)
        names.select { it.length <= MOST }.uniq { it.unicode_normalize(:nfc).downcase }.first(MOST)
      end
    end
  end
end
