# Obsidian in HTMseek: manual

This plugin adds one kind of source: an Obsidian vault on the computer that runs HTMseek. Its notes and PDF files become documents of a collection, with the links between the notes, their tags and their properties. It adds things to narrow a search by (**Folder**, **Authors**, **Property**), a column of **Obsidian tags**, two lines in the drawer of a note (**Also called**, **Created**), and a section of settings.

**It needs the Folders plugin (htmseek-files).** A vault is read with what that plugin reads a folder with. HTMseek does not start with this plugin and without that one.

It reads a vault; it does not write to it, and it does not read Obsidian's own settings. It understands a part of what Obsidian understands. That part is listed below, and so is what is not understood.

What holds for every source (schedules, readings that miss too much, forgetting, the steps the models take) is in HTMseek's manual, on the page *Sources*. What holds for every folder is in the manual of the Folders plugin. This appendix says what this plugin adds.

HTMseek's manual is the folder `docs/` of [its repository](https://github.com/MadBomber/htmseek); the pages named here are pages of it.

## What it needs

- **The Folders plugin.** Both come with HTMseek. If the Folders plugin is left out and this one is not, HTMseek does not start and says: *htmseek-obsidian needs the plugin files, which is not installed. Install htmseek-files (docs/managing/plugins.md says how), or take htmseek-obsidian out.*
- **A vault that the server can read.** The vault is on the computer that runs HTMseek, or on a disk mounted there. Obsidian itself does not have to be installed there.
- **`pdftotext` for the PDF files of the vault**, as the Folders plugin needs it. Without it the notes are read, and each PDF is reported as *pdftotext is not installed*.
- **No network and no key.**

Three things of the Folders plugin hold here without change. Its manual has the details.

- **Which folders may be attached.** `HTMSEEK_FILES_ROOTS` and the list of folders that are never read hold for vaults too. The sentences are the same, with *Vault* in front: *Vault: Give the full path of a folder, such as /home/me/notes.*
- **Hidden files and links of the file system.** Neither is read, so nothing outside the vault is read.
- **What stops a reading or makes it incomplete.** A vault that is not there, a folder inside it that may not be read, more than 50,000 files: the same sentences, the same meaning.

## Before you attach a vault

Every note and every PDF of the vault is stored in the collection and goes to the models. In a public collection, visitors can find and read it. A vault often holds private notes beside the ones you mean to share. Attach only a vault that everybody who sees the collection may read as a whole.

## Attaching a vault

Open **Sources**, press **Attach a source** and choose **Obsidian vault**. The form has these fields:

| Field | What it means | Starts as |
|---|---|---|
| **Name** | Your name for the source. | empty |
| **Vault** | The full path of the folder that Obsidian opens. Under it stands: *The full path of a vault on the server, such as /home/me/vault: the folder that holds .obsidian. Whether it is there is seen when it is read.* | empty |
| **Read it** | How often the vault is looked at. The shortest choice is *every 5 minutes*. | *every hour* |
| **New documents each time, at most** | How many new notes one reading takes. From 1 to 10,000. Under it stands: *New notes taken in one reading. The others come with the next ones.* | 200 |
| **For this source only** | The settings below, for this vault alone, and those that HTMseek gives every source. An empty field means what the Settings page says. | empty |

Press **Add and read it**. Whether the vault exists is not checked when you save.

The folder must hold a folder named `.obsidian`, directly in it. If it does not, every reading fails with: *This folder is no Obsidian vault: it has no .obsidian folder. Give the folder that Obsidian opens.* A folder inside a vault is not a vault. To read a part of a vault, or a folder of notes that Obsidian never opened, attach it as a **Folder** instead; links, `#tags` in the text and properties are then not read.

Each vault is one source. A collection can have several.

## Settings

An administrator finds them under **Settings**, in the group **Sources**, section **Obsidian vaults**. The Settings page lists each by its key. The form of one source shows them by their title: the first as the field **New documents each time, at most**, the other three under **For this source only**. All four can be set for one source.

| Title in the form | Key on the Settings page | Default | Limits |
|---|---|---|---|
| New notes each time | `limit` | 200 | 1 to 10,000 |
| Folders of templates | `templates` | `Templates` | folders, with commas between them |
| Further properties | `properties` | `none` | at most 20 keys, with commas between them |
| Largest file, in MB | `largest_mb` | 100 | 1 to 100 |

**Folders of templates.** Nothing in these folders is read. Write each as its path from the top of the vault, such as `Templates, Meta/Snippets`. Large and small letters are the same. A folder of that name deeper in the vault is not left out unless you write its path. Obsidian's own setting for the templates folder is not read, so name the folder here if yours is called otherwise. When you add a folder here, its notes count as deleted.

**Further properties.** The keys of properties that **Property** shows, beside `status`, `type`, `category` and `project`, which are always shown. Write `none` for no more. Of more than 20 keys the first 20 count. After a change, the next readings read every note again.

**Largest file, in MB.** This is the limit for the PDF files of a vault. A note is never read beyond 1 MB, whatever this setting says.

There is no setting for the endings and none for dates from the file: a vault is read for files ending in `.md` and `.pdf` only, and a note without a date in its properties has none.

## What is read

| | |
|---|---|
| Notes | Every file ending in `.md`, in the vault and all folders below it, up to 1 MB each. |
| PDF files | Every file ending in `.pdf`, as the Folders plugin reads one. Its title is the name of the file without its ending. It has no date, tags, links or properties. |
| Left out | `.obsidian`, `.trash` and every other hidden file or folder. The folders of templates. Drawings of Excalidraw (files ending in `.excalidraw.md`). Canvases, bases, pictures, sound and films. Files with other endings, such as `.txt` or `.markdown`. |
| Not kept | A note without text, or with properties only: *no text in it*. A note of more than 1 MB: *it is larger than 1 MB*. A file ending in `.md` that is no text: *it is not a text file*. |

Each file is one document. A note that is renamed or moved is one deleted document and one new one.

| Of a document | Comes from |
|---|---|
| Title | `title` of the properties, else the name of the file without `.md`. A heading in the note does not become the title. A first line that is a heading and says the title is left out of the text. |
| Date | `date` of the properties, else `created`. A value with a time of day and no time zone is taken as UTC, and its day is the day in the time zone of the server. So it can be a day off from what you wrote. |
| Author | `author` or `authors`, one name or a list. |
| Text | The note without its properties, with the changes described under **The text of a note**. |

## Properties

The properties are the YAML at the head of a note, between two lines of dashes.

```markdown
---
title: Ferns in shade
created: 2026-03-04
author: Ann Lee
aliases: [Shade ferns]
status: draft
tags: [garden/shade]
---
```

| Shown as | Where | Comes from |
|---|---|---|
| **Property** | a list beside the results of **Search** to narrow by, and the drawer | `status`, `type`, `category`, `project`, and the keys of **Further properties**. Each value is one choice, written with its key: *status: draft*. A list gives one choice for each value. Yes and no are *true* and *false*. |
| **Authors** | a list beside the results to narrow by, and the drawer | `author` or `authors` |
| **Folder** | a list beside the results to narrow by, and the drawer | the folder of the note below the top of the vault; a note at the top has none |
| **Also called** | the drawer | `aliases` or `alias` |
| **Created** | the drawer | `created`, a date. With a time of day and no time zone it can be a day off, as said above |

The lists are offered in a collection that has a vault for a source. With the plugin `htmseek-authors` the authors are in the **People** panel of a search instead, which counts persons, however their names are written.

Keys may be written in large or small letters. A value is a text, a number or a date. A choice of **Property** is cut at 200 characters, its key and the colon included. Of a list the first 20 values are taken. `[[Name]]` in a value reads as *Name*.

The properties are not read at all, and stay in the text of the note, when they are not keys and values in valid YAML, are larger than 64 KB, use YAML's references (`*name`), or hold a value that YAML reads as a symbol, such as `icon: :star`. Such a note has no title, date, author, tags or properties from its head. Put quotes around such a value: `icon: ":star"`.

## Tags

The `#tags` in the text of a note and the `tags` (or `tag`) of its properties are tags of the document, as they are written. **Search** counts them in a column named **Obsidian tags**. A tag with a slash has levels: `#garden/shade` is `shade` below `garden`. These tags are kept apart from the tags that the models make.

What counts as a tag in the text:

- a `#` at the start of a line or after a blank, followed by letters, digits, `_`, `-`, `/` or emoji;
- a `#` right after a link, without a blank: `[[Note]]#garden` has the tag `garden`;
- also among the words of a heading: `# Plans for #garden` has the tag `garden`.

What does not:

- a `#` in code or in a comment;
- the signs of a heading: `## Part`;
- the end of an address: `https://example.org/a#part`;
- the heading of a link: `[[Note#Heading]]`;
- a tag of digits only, such as `#2026`.

Empty levels are dropped: `#a//b` is `a/b`. A tag of the properties counts only if it could stand as a `#tag` in the text; `c++` does not. Large and small letters are one tag, written as it first appears in the note. Of one note the first 100 tags are kept, and none longer than 100 characters.

## Links

These are links from one document to another:

| Written | Kind |
|---|---|
| `[[Note]]`, `[[folder/Note]]`, `[[Note\|words]]`, `[[Note#Heading]]`, `[[Note#^block]]` | link |
| `![[Note]]`, `![[paper.pdf]]` | embed |
| `[words](folder/Note.md)`, `[words](paper.pdf)`, `[words](<My note.md>)`, `[words](My%20note.md)` | link |
| `![words](paper.pdf)` | embed |

The drawer of a note lists them under **Links to** and **Linked from**, each with its kind. The **Graph** tab draws them between the documents.

A Markdown link counts only when its address ends in `.md` or `.pdf` and does not begin with a scheme such as `https:`. A link to a heading or a block leads to the note as a whole.

Which note a name means is decided in this order:

1. the path as it is written, from the top of the vault;
2. else the note of that name in the folder of the linking note;
3. else, of all notes whose path ends so, the one in the fewest folders; among equals the one in or below the folder of the linking note, then the one with the shorter path, then the first by the alphabet.

`[[./Note]]` looks in the folder of the linking note first. A path with `..` counts from the folder of the linking note. Large and small letters are the same, and so are the two ways of writing an accent.

What is no link:

- a link in code, in a comment or in the properties;
- a link of a note to itself, such as `[[#Heading]]`;
- a link to a picture, sound, film, canvas or base;
- a path that leaves the vault, or begins with `/` or `~`;
- a name with a part that begins with a dot or is longer than 255 bytes.

A link to a note that does not exist yet is kept, and leads there once the note exists. Of one note the first 1,000 links are kept. The count is of what is written like a link, wikilinks and Markdown links each by themselves, before those that are no links to a document are dropped. So a note with more than 1,000 links to web addresses can lose links to notes that come after them.

A link leads only to a document of the same vault. With two vaults in one collection, no link goes from a note of one to a note of the other.

## The text of a note

The text is stored as it is written, with these changes:

| In the note | In the text |
|---|---|
| `[[Note]]` | *Note* |
| `[[Note\|words]]`, `[words](Note.md)` | *words* |
| `[[Note#Heading]]` | *Note > Heading* |
| `![[Note]]` | *Note*. The text of the embedded note is not put in its place. |
| `![[photo.png\|A fern]]` | *A fern*. Without a caption, or with a size only (`![[photo.png\|200]]`), nothing. |
| `%% comment %%`, `<!-- comment -->` | nothing |
| a block's name at the end of a line: `^name` | nothing |

Code stays as it is. The drawer draws the text as Markdown, and the passage under a result shows the words without the signs.

## What of Obsidian's syntax is not understood

- **Embeds do not bring in text.** `![[Note]]` is a link of the kind *embed*; what the other note says is not repeated here.
- **Aliases do not name notes.** `[[Shade ferns]]` does not lead to the note that has this alias. Aliases are shown under **Also called** and nothing more.
- **Headings and blocks are not places.** `[[Note#Heading]]` leads to the note.
- **Obsidian's settings are not read.** The folder of templates, the folder of attachments and the way Obsidian writes new links have no effect. Names are always found in the order given above.
- **Only the head gives properties.** A line such as `status:: draft` in the text is text.
- **Callouts, highlights (`==words==`), footnotes, formulas, queries and tasks** are not treated in any way of their own. They stay in the text as they are written. One exception: a `^` with letters or digits at the end of a line, after a blank, is taken for the name of a block and removed, also inside a formula.
- **Canvases, bases and Excalidraw drawings** give no documents.
- **Addresses that begin with `obsidian:`** stay in the text as they are written and are no links.
- A wikilink with a line end or a square bracket inside it, or with more than 500 characters between the brackets, is not read as one.

## The first reading, and the ones after

A reading needs no network. It walks through the whole vault and **opens every note, every time**, to see where its links lead now. So looking at a large vault takes longer than looking at a folder of the same size, also when nothing changed. That is why a vault starts with *every hour*.

One reading takes the newest new notes, up to **New documents each time, at most**. With the defaults that is 200 notes every hour, so a vault of 2,000 notes is stored after ten readings, if nothing else limits them. Choose a shorter time under **Read it**, or a higher number, to have it sooner.

A note is read again when its size or its time of change differs, and also when one of its links leads to another note than before. So when you rename a note, the notes that link to it are read again once. A link beyond the first 1,000 of a note is not looked at for this.

HTMseek itself limits one reading in time and in megabytes of text, and the models then read each stored document step by step. Both are the same for every source: see HTMseek's manual.

**After an update of the plugin.** After an update that brings another version of the plugin, each source of this kind asks once more, at its next reading, for what it could not take before.

## Changed and deleted notes

A vault starts with these choices: a changed note **replaces** its old text, and a deleted note is **forgotten**. You can choose otherwise for one source, or for all vaults in the settings. HTMseek's manual says what each choice does, and when it asks before it forgets many documents at once.

A note that has lost its text counts as deleted. A folder that you rename takes all its notes with it: they are deleted under the old name and new under the new one, and come back at the pace of the readings.

## Removing the source, or leaving the plugin out

**Removing a vault.** The names of notes mean something in their vault only, so the documents go with the source. Before you press **Remove the source**, the page says: *Its N documents will be removed with it, from the memory too.*

**Leaving the plugin out.** HTMseek runs without it when it is started with `HTMSEEK_PLUGINS=plugins:-obsidian`. The top of the **Plugins** page and of the **Sources** page then says: *htmseek-obsidian is installed and not loaded: HTMSEEK_PLUGINS leaves it out (-obsidian). Its sources are not read.* The vaults stay attached and show *plugin not installed* where the next reading would stand. Their documents stay in the collection. The columns **Folder**, **Author**, **Property** and **Obsidian tags** are not offered for them, and the texts are shown as plain text. When the plugin is loaded again, the vaults are read again.

**Leaving the Folders plugin out** means leaving this one out too: `HTMSEEK_PLUGINS=plugins:-files:-obsidian`.

## Known gaps

- A part of a vault cannot be attached as a vault, and single folders cannot be left out except as folders of templates.
- Files ending in `.markdown` or `.txt` in a vault are not read.
- A note has a date only from `date` or `created`. The time of change of the file is not used.
- The text of an embedded note is not included.
- Aliases are not used to find the note of a link.
- No link leads from one vault to another.
- Every reading opens every note. There is no quicker look for a vault where nothing changed.
- Obsidian's own settings are not read.
