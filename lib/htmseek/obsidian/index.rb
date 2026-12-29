# frozen_string_literal: true

module Htmseek
  module Obsidian
    # Which document of a vault a name means, as Obsidian decides it: the path as
    # written, else the one beside the note, else the shortest path that ends so.
    # Case does not matter. Only the keys that it was given are ever named, but
    # for a name that nobody has: that leads to the key such a note would get
    class Index
      # Files that a link may name and that are no documents
      OTHERS = %w[png jpg jpeg gif bmp svg webp avif mp3 wav m4a 3gp flac ogg oga opus mp4 webm ogv mov mkv canvas base].freeze
      # What leads out of the vault, or is no path of one
      OUTSIDE = %r{\A[/~]|\\|\0|\A[a-z]:|(?:\A|/)\.\.(?:/|\z)}i

      # What no name of a file should hold: signs of control, ends of lines, and what is not seen or turns the writing round
      UNSEEN  = /[\p{Cc}\p{Zl}\p{Zp}\u200B\u2060\uFEFF\u202A-\u202E\u2066-\u2069]/
      LONGEST = 255 # bytes of one part of a path
      # A path that goes up
      UP = %r{(?:\A|/)\.\.(?:/|\z)}

      # @param path [String] with "." and ".." in it
      # @return [String, nil] without them; nil: it leads out of the vault
      def self.tidy(path)
        path.split("/").each_with_object([]) do |part, kept|
          next if part.empty? || part == "."
          next kept << part unless part == ".."
          return nil if kept.empty?

          kept.pop
        end.join("/")
      end

      # @return [String] as names are compared
      def self.fold(path) = path.unicode_normalize(:nfc).downcase

      # A key is written in one way, as the folder writes those it lists: composed, without empty parts
      #
      # @param target [String]
      # @return [String, nil] with ".md" where no ending of a document is; nil for what leads to none
      def self.path_of(target)
        return if target.match?(OUTSIDE) || target.match?(UNSEEN) || OTHERS.include?(File.extname(target).delete_prefix(".").downcase)

        tidied = tidy(target.unicode_normalize(:nfc)).to_s
        path = tidied.match?(Reference::DOCUMENT) ? tidied : "#{tidied}.md"
        path unless tidied.empty? || path.split("/").any? { it.start_with?(".") || it.bytesize > LONGEST }
      end

      # @param keys [Array<String>] of the documents: their paths below the vault
      def initialize(keys)
        pairs = keys.sort.map { [ it, Index.fold(it) ] }
        @paths = pairs.reverse.to_h(&:reverse)
        @names = pairs.group_by { File.basename(it.last) }
        @found = {}
      end

      # @param target [String] as written, without heading
      # @param from [String] the key of the note it is written in
      # @return [String, nil] a key; nil: it leads to no document
      def resolve(target, from:)
        folder = folder_of(from)
        asked = [ Index.fold(target), folder ]
        @found.fetch(asked) { @found[asked] = find(target, folder) }
      end

      private

      # @return [String, nil]
      def find(target, folder)
        return upward(target, folder) if target.match?(UP)

        beside = target.start_with?("./")
        path = Index.path_of(target)
        return unless path

        near = @paths[Index.fold("#{folder}#{path}")]
        (near if beside) || @paths[Index.fold(path)] || near || shortest(path, folder) || path
      end

      # @return [String, nil] where a path with ".." leads from that folder, if it stays in the vault
      def upward(target, folder)
        path = Index.tidy("#{folder}#{target}")&.then { Index.path_of(it) }
        path && (@paths[Index.fold(path)] || path)
      end

      # @return [String] "" for the top, else with "/" at its end
      def folder_of(key) = key.rindex("/").then { it ? key[0..it] : "" }

      # @return [String, nil]
      def shortest(path, folder)
        wanted = Index.fold(path)
        below = Index.fold(folder)
        ending_so(wanted).min_by { rank(*it, below) }&.first
      end

      # @return [Array<Array(String, String)>] keys that end in that path, each with its folded form
      def ending_so(wanted)
        ending = "/#{wanted}"
        @names.fetch(File.basename(wanted), []).select { it.last.end_with?(ending) }
      end

      # @return [Array] the less, the sooner it is the one that is meant
      def rank(key, folded, below) = [ key.count("/"), folded.start_with?(below) ? 0 : 1, key.length, key ]
    end
  end
end
