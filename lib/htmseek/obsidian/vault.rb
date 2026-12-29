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
      MARK    = ".obsidian"     # the folder that Obsidian keeps in a vault
      MOST    = 1024 * 1024    # bytes of a note: its signs are looked at one by one
      DRAWING = ".excalidraw.md" # a drawing that is kept as a note

      # doubt - why it cannot be read, or nil
      Listed = Data.define(:key, :stamp, :doubt)
      # complete, held - as Files::Folder::Walk has them
      Listing = Data.define(:files, :complete, :held)

      # @param path [String] of the vault
      # @param templates [String] folders below it that are left out, with commas between them
      # @param properties [String] further keys of the front matter, likewise
      # @param pdftotext [Files::Pdftotext] or what stands in for it
      # @param largest [Integer] bytes; a larger file is not read
      def initialize(path, templates: "", properties: "", pdftotext: Files::Pdftotext.new, largest: Files::Reader::LARGEST)
        @folder     = Files::Folder.new(path, endings: ENDINGS)
        @reader     = Files::Reader.new(@folder, pdftotext:, largest:)
        @templates  = templates.to_s.split(",").map { Index.fold(it.strip.gsub(%r{\A/+|/+\z}, "")) }.reject(&:empty?)
        @properties = Head.keys(properties)
      end

      # Every note is opened for it: where its links lead is part of its stamp, and the core
      # keeps nothing else of a note between two readings
      #
      # @return [Listing] the newest first
      # @raise [Files::NoFolder]
      def listing
        walk = @folder.walk
        found = walk.files.select { |file| kept?(file.key) }
        index = Index.new(found.map(&:key))
        Listing.new(files: found.map { listed(it, index) }, complete: walk.complete, held: walk.held)
      end

      # @return [Boolean] whether Obsidian has opened this folder as a vault
      # @raise [Files::NoFolder]
      def vault? = File.directory?(File.join(@folder.root, MARK))

      # @param key [String]
      # @return [Page]
      # @raise [Files::Missing, Files::Nothing, Files::Unreadable, Files::NoFolder]
      def read(key)
        raise Files::Missing, "There is no such file here" unless kept?(key)
        return Page.of_file(@reader.read(key)) unless note?(key)

        page = Page.from(note(key), key:, index:, properties: @properties)
        raise Files::Empty, "no text in it" if page.text.empty?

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
        bytes = @folder.open(key) { |io, found| io.read(most + 1).to_s unless found.size > most }
        raise Files::Nothing, "it is larger than #{most.fdiv(1024 * 1024).ceil} MB" if bytes.nil? || bytes.bytesize > most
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

      # @return [Integer] bytes that a note may have: the least of the setting and of what is read of one
      def most = @most ||= [ @reader.most("a.md"), MOST ].min

      def note?(key) = File.extname(key).casecmp?(".md")

      # @return [Listed]
      def listed(found, index)
        key = found.key
        base = "#{@reader.stamp(**found.to_h)}:o#{VERSION}"
        doubt = found.doubt
        return Listed.new(key:, stamp: base, doubt:) if doubt || !note?(key)

        Listed.new(key:, stamp: "#{base}:#{digest(links_in(key), key, index)}", doubt: nil)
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
