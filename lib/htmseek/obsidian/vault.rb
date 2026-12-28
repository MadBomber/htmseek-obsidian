# frozen_string_literal: true

require "digest"
require "json"

module Htmseek
  module Obsidian
    # A vault on the disk: its notes and PDFs, each with a stamp, and one of them
    # as a Page. Hidden folders, such as .obsidian and .trash, are left out by the
    # Folder of the files plugin, which opens nothing outside the vault
    class Vault
      # Raised when the same note would be read in another way than before
      VERSION = 1
      ENDINGS = %w[md pdf].freeze
      DRAWING = ".excalidraw.md" # a drawing that is kept as a note
      MEMO    = 2048             # bytes of what may be written down about a note

      # memo  - the names a note links to, to be given back at the next listing; or nil
      # doubt - why it cannot be read, or nil
      Listed = Data.define(:key, :stamp, :memo, :doubt)
      # complete - false when files may be missing
      Listing = Data.define(:files, :complete)

      # @param path [String] of the vault
      # @param templates [String] folders below it that are left out, with commas between them
      # @param properties [String] further keys of the front matter, likewise
      # @param pdftotext [Files::Pdftotext] or what stands in for it
      def initialize(path, templates: "", properties: "", pdftotext: Files::Pdftotext.new)
        @folder     = Files::Folder.new(path, endings: ENDINGS)
        @reader     = Files::Reader.new(@folder, pdftotext:)
        @templates  = templates.to_s.split(",").map { Index.fold(it.strip.gsub(%r{\A/+|/+\z}, "")) }.reject(&:empty?)
        @properties = Head.keys(properties)
      end

      # @param known [Hash] key => the memo of the listing before
      # @return [Listing] the newest first
      # @raise [Files::NoFolder]
      def listing(known: {})
        walk = @folder.walk
        found = walk.files.select { |file| kept?(file.key) }
        index = Index.new(found.map(&:key))
        Listing.new(files: found.map { listed(it, index, known[it.key]) }, complete: walk.complete)
      end

      # @param key [String]
      # @return [Page]
      # @raise [Files::Missing, Files::Nothing, Files::Unreadable, Files::NoFolder]
      def read(key)
        raise Files::Missing, "There is no such file here" unless kept?(key)
        return Page.of_file(@reader.read(key)) unless note?(key)

        page = Page.from(note(key), key:, index:, properties: @properties)
        raise Files::Nothing, "no text in it" if page.text.empty?

        page
      end

      # @return [Index] of all that is there now
      # @raise [Files::NoFolder]
      def index = @index ||= Index.new(@folder.walk.files.map(&:key).select { kept?(it) })

      # @return [Boolean] whether the file of this key is one that is read
      def kept?(key)
        folded = Index.fold(key)
        !folded.end_with?(DRAWING) && @templates.none? { folded.start_with?("#{it}/") }
      end

      # @param key [String]
      # @return [String] the whole text of a note
      def note(key)
        bytes = @folder.open(key) { |io, _| @reader.bytes(io, key) }
        text = Files::Decoding.text(bytes)
        raise Files::Nothing, "it is not a text file" if Files::Decoding.binary?(text)

        Files::Decoding.clean(text)
      end

      # @return [Array<String>] the names a note links to; none when it cannot be read
      def links_in(key)
        Page.targets(note(key))
      rescue Files::Missing, Files::Nothing, Files::Unreadable
        []
      end

      private

      def note?(key) = File.extname(key).casecmp?(".md")

      # @return [Listed]
      def listed(found, index, memo)
        key = found.key
        base = "#{@reader.stamp(**found.to_h)}:o#{VERSION}"
        doubt = found.doubt
        return Listed.new(key:, stamp: base, memo: nil, doubt:) if doubt || !note?(key)

        targets = remembered(memo, base) || links_in(key)
        Listed.new(key:, stamp: "#{base}:#{digest(targets, key, index)}", memo: written_down(base, targets), doubt: nil)
      end

      # @return [Array<String>, nil] the names that were written down of the note as it is now
      def remembered(memo, base)
        case (memo.values_at("s", "t") if memo.is_a?(Hash))
        in [ ^base, Array => targets ] then targets if targets.all?(String)
        else nil
        end
      end

      # @return [Hash, nil] nil when it would be too much
      def written_down(base, targets)
        memo = { "s" => base, "t" => targets }
        memo if JSON.generate(memo).bytesize <= MEMO
      end

      # Of where the names lead, and of what else would have the note read differently
      #
      # @return [String]
      def digest(targets, key, index)
        keys = targets.filter_map { index.resolve(it, from: key) }.uniq.sort - [ key ]
        Digest::SHA256.hexdigest(JSON.generate([ keys, @properties ]))[0, 24]
      end
    end
  end
end
