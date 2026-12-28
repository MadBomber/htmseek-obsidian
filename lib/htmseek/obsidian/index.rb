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

      # @return [String] as names are compared
      def self.fold(path) = path.unicode_normalize(:nfc).downcase

      # @param target [String]
      # @return [String, nil] with ".md" where no ending of a document is; nil for what leads to none
      def self.path_of(target)
        return if target.empty? || target.match?(OUTSIDE) || OTHERS.include?(File.extname(target).delete_prefix(".").downcase)

        target.match?(Reference::DOCUMENT) ? target : "#{target}.md"
      end

      # @param keys [Array<String>] of the documents: their paths below the vault
      def initialize(keys)
        ordered = keys.sort
        @paths = ordered.reverse.to_h { [ Index.fold(it), it ] }
        @names = ordered.group_by { Index.fold(File.basename(it)) }
      end

      # @param target [String] as written, without heading
      # @param from [String] the key of the note it is written in
      # @return [String, nil] a key; nil: it leads to no document
      def resolve(target, from:)
        beside = target.start_with?("./")
        path = Index.path_of(target.delete_prefix("./"))
        return unless path

        folder = folder_of(from)
        near = @paths[Index.fold("#{folder}#{path}")]
        (near if beside) || @paths[Index.fold(path)] || near || shortest(path, folder) || path
      end

      private

      # @return [String] "" for the top, else with "/" at its end
      def folder_of(key) = key.rindex("/").then { it ? key[0..it] : "" }

      # @return [String, nil]
      def shortest(path, folder)
        wanted = Index.fold(path)
        ending = "/#{wanted}"
        below = Index.fold(folder)
        @names.fetch(File.basename(wanted), []).select { Index.fold(it).end_with?(ending) }
              .min_by { [ it.count("/"), Index.fold(it).start_with?(below) ? 0 : 1, it.length, it ] }
      end
    end
  end
end
