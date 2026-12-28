# frozen_string_literal: true

module Htmseek
  module Obsidian
    # What one document of a vault says
    #
    # text     - as it is read, without front matter
    # links    - Array of Linked
    # tags     - as written, without "#"; left_out - those of which nothing can be stored
    class Page < Data.define(:title, :date, :created, :authors, :aliases, :properties, :tags, :left_out, :links, :text)
      # to - the key of the other document; kind - "link" or "embed"
      Linked = Data.define(:to, :kind) do
        def to_a = [ to, kind ]
      end

      # @param note [String] the whole file, as Files::Decoding.clean gives it
      # @param key [String] its path below the vault
      # @param index [Index] of the vault
      # @param properties [Array<String>] keys of the front matter
      # @return [Page]
      def self.from(note, key:, index:, properties: Head::PROPERTIES)
        meta, body = Files::FrontMatter.split(note)
        head = Head.of(meta, properties:)
        mask = Mask.of(body)
        references = Reference.all(body, masked = mask.text)
        title = head.title || File.basename(key, ".*")
        tags, left_out = Tags.sorted(Tags.of_head(meta) + Tags.inline(masked))
        new(**head.to_h, title:, tags:, left_out:, links: links(references, key, index),
            text: Files::Note.without_heading(Readable.text(body, mask, references), title).strip)
      end

      # @param note [Files::Note] of a file that has no links, such as a PDF
      # @return [Page]
      def self.of_file(note)
        new(title: note.title, date: note.date, created: nil, authors: note.authors, aliases: [], properties: [],
            tags: [], left_out: [], links: [], text: note.body)
      end

      # @return [Array<String>] the names that a note links to, each once
      def self.targets(note)
        body = Files::FrontMatter.split(note).last
        Reference.all(body, Mask.of(body).text).map(&:target).reject(&:empty?).uniq
      end

      # @return [Array<Linked>] each once; none to the note itself
      def self.links(references, key, index)
        references.filter_map do |reference|
          target = reference.target
          to = (index.resolve(target, from: key) unless target.empty?)
          Linked.new(to:, kind: reference.embed ? "embed" : "link") if to && to != key
        end.uniq
      end
    end
  end
end
