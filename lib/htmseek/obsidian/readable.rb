# frozen_string_literal: true

module Htmseek
  module Obsidian
    # A note as it is read: words where it had links, and neither comments nor
    # the names of blocks
    module Readable
      BLOCK_NAME = /(?:^|[ \t]+)\^[A-Za-z0-9-]+[ \t]*$/
      SIZE       = /\A\d+(?:x\d+)?\z/

      module_function

      # @param note [String]
      # @param mask [Mask] of it
      # @param references [Array<Reference>] found in it
      # @return [String]
      def text(note, mask, references)
        cuts = references.map { [ it.from, it.to, words(it) ] }
        cuts += mask.hidden.map { |from, to| [ from, to, "" ] }
        cuts += block_names(mask.text).map { |from, to| [ from, to, "" ] }
        spliced(note, cuts)
      end

      # @param value [String] such as a title of the front matter
      # @return [String]
      def plain(value) = text(value, Mask.of(value), Reference.all(value, value))

      # @return [String] what is read in the place of a link
      def words(reference)
        return reference.shown.empty? ? name(reference) : reference.shown if reference.style == :markdown

        picture = Index::OTHERS.include?(File.extname(reference.target).delete_prefix(".").downcase)
        shown = reference.shown
        return shown && !(reference.embed && shown.match?(SIZE)) ? shown : "" if picture && reference.embed

        shown || name(reference)
      end

      # @return [String] such as "Note > Heading"
      def name(reference)
        note = File.basename(reference.target).sub(/\.md\z/i, "")
        [ note, reference.heading ].reject { it.to_s.empty? }.join(" > ")
      end

      # @return [Array<Array(Integer, Integer)>]
      def block_names(masked)
        masked.to_enum(:scan, BLOCK_NAME).map { Regexp.last_match.byteoffset(0) }
      end

      # @param cuts [Array<Array(Integer, Integer, String)>] bytes from, to, and what comes instead
      # @return [String]
      def spliced(text, cuts)
        done = 0
        pieces = cuts.sort_by { [ it[0], -it[1] ] }.filter_map do |from, to, words|
          next if from < done

          piece = text.byteslice(done...from) + words
          done = to
          piece
        end
        pieces.join + text.byteslice(done..)
      end
    end
  end
end
