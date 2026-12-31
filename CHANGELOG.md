# Changelog

## 0.1.0 (not released)

- The Obsidian plugin of HTMseek as a gem of its own. Until now it was the folder `plugins/obsidian` of the application; its history is kept here.
- What it does is unchanged: the notes of a vault on the server, read as documents of a collection, with their links, tags and properties.
- It depends on the gem `htmseek-files`, whose library it reads a vault with. Until now that was the folder `plugins/files` beside it.
- `Htmseek::Obsidian::VERSION`.
- `test/names_test.rb`: the plugin and its tests name nothing of the application that is not public.
- `docs/manual.md`: what the plugin adds to HTMseek, for those who use it. It is in the package.
