# frozen_string_literal: true

module Htmseek
  module Obsidian
    # A place in a note that names another file: a wikilink, or a link of Markdown
    #
    # from, to - its bytes in the note
    # target   - the name or path as written; "" for the note itself
    # heading  - of a place within, or nil; block - likewise, or nil
    # shown    - the words written for it, or nil
    # embed    - whether it begins with "!"
    # style    - :wiki or :markdown
    class Reference < Data.define(:from, :to, :target, :heading, :block, :shown, :embed, :style)
      WIKI     = /(?<!\\)(!)?\[\[([^\[\]\n]{1,500})\]\]/
      MARKDOWN = /
        (?<!\\)(!)?\[([^\[\]\n]{0,500})\]
        \([ \t]*(<[^<>\n]{1,1000}>|(?:[^()\s]|\([^()\s]{0,200}\)){1,1000})
        (?:[ \t]+(?:"[^"\n]{0,300}"|'[^'\n]{0,300}'))?[ \t]*\)
      /x
      SCHEME   = /\A[a-z][a-z0-9+.-]*:/i
      DOCUMENT = /\.(?:md|pdf)\z/i
      MOST     = 1000 # of one note

      # @param note [String]
      # @param masked [String] the same, as Mask gives it
      # @return [Array<Reference>] in their order, no more than MOST
      def self.all(note, masked)
        (wikilinks(note, masked) + markdown(note, masked)).sort_by(&:from).first(MOST)
      end

      # @return [Array<Reference>]
      def self.wikilinks(note, masked)
        matches(WIKI, masked).filter_map { wikilink(note, it) }
      end

      # @return [Array<Reference>]
      def self.markdown(note, masked)
        matches(MARKDOWN, masked).filter_map { markdown_link(note, it) }
      end

      # @return [Array<MatchData>]
      def self.matches(pattern, masked)
        masked.to_enum(:scan, pattern).lazy.map { Regexp.last_match }.first(MOST)
      end

      # @return [String] what the note says where the mask matched
      def self.said(note, match, group)
        from, to = match.byteoffset(group)
        note.byteslice(from...to) if from
      end

      # A "|" in a table is written "\|"
      #
      # @return [Reference, nil]
      def self.wikilink(note, match)
        named, shown = said(note, match, 2).split(/\\?\|/, 2).map(&:strip)
        target, within = named.to_s.split("#", 2).map(&:strip)
        target = target.to_s
        return if target.empty? && within.to_s.empty?

        place(match, target, within, shown: (shown unless shown.to_s.empty?), style: :wiki)
      end

      # @return [Reference, nil] nil unless it leads to a note or a PDF
      def self.markdown_link(note, match)
        address = said(note, match, 3).delete_prefix("<").delete_suffix(">")
        return if address.match?(SCHEME)

        target, within = address.split("#", 2).map { decoded(it) }
        return unless target&.match?(DOCUMENT)

        place(match, target, within, shown: said(note, match, 2), style: :markdown)
      end

      # @return [Reference]
      def self.place(match, target, within, shown:, style:)
        from, to = match.byteoffset(0)
        block = within[1..] if within&.start_with?("^")
        heading = within.split("#").map(&:strip).reject(&:empty?).join(" > ") if within && !block
        new(from:, to:, target:, heading: (heading unless heading.to_s.empty?), block:, shown:, embed: !match[1].nil?, style:)
      end

      # @return [String] with what "%20" and the like stand for
      def self.decoded(address)
        address.gsub(/(?:%\h\h)+/) { [ it.delete("%") ].pack("H*").force_encoding(Encoding::UTF_8) }.scrub("\uFFFD")
      end
    end
  end
end
