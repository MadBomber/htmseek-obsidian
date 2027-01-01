# htmseek-obsidian

**This gem is a plugin for [HTMseek](https://github.com/MadBomber/htmseek)**, a Rails application that reads documents into an [HTM](https://github.com/MadBomber/htm) memory and lets you search them. It adds Obsidian vaults as a source.

With this plugin a collection can have a vault of [Obsidian](https://obsidian.md) as a source. An administrator gives the full path of the folder that Obsidian opens, the one that holds `.obsidian`, on the computer that runs HTMseek. Its notes are read:

- every file ending in `.md`, and the PDF files, in the vault and all folders below it;
- with the links between them: `[[Note]]`, `[[Note|words]]`, `[[Note#Heading]]`, the embed `![[Note]]` and Markdown links to a note, found as Obsidian finds a name;
- with their `#tags` and the `tags` of their properties, as tags of the document;
- with their properties, which the search narrows by: `status`, `type`, `category`, `project` and those you name, the author and the folder.

`.obsidian`, `.trash`, the folders of templates, canvases, attachments and drawings of Excalidraw are left out. A link leads only to a note of the same vault. How to attach a vault, and what to be careful with, is in HTMseek's manual, under *Managing > Obsidian vaults*.

What you see of it in HTMseek, and what of Obsidian's syntax is understood, is in [the manual of this plugin](docs/manual.md).

## What it needs

- **[htmseek-files](https://github.com/MadBomber/htmseek-files)**, the plugin for folders. A vault is read with its library, `Htmseek::Files`, so what that plugin says about which folders may be read (`HTMSEEK_FILES_ROOTS`), about sizes and about PDF files holds here too. The gemspec names it as a dependency, and the plugin declares it to HTMseek (`plugin.needs "files"`): HTMseek does not start with this plugin and without that one, and says what to install.
- **HTMseek.** It is an application and no gem, so this gem cannot name it as a dependency. Its version says which: the first two numbers are HTMseek's, so 0.4.x is for HTMseek 0.4, and HTMseek does not start with a plugin of another 0.x. The third number is this gem's own. Version 0.4.0 is built against HTMseek 0.4.0 on htm 0.4.1. It uses only what HTMseek's guide lists as public (`docs/writing-plugins/api.md` there), and `test/names_test.rb` holds it to that.
- Ruby 4.1 or later, as HTMseek does.

## Installing

HTMseek's own `Gemfile` names this gem and htmseek-files, in its group `plugins`. So an installation of HTMseek has both after

```sh
bundle install
```

and there is nothing else to do: **Plugins** in HTMseek lists *Obsidian*, and **Sources** offers it.

The released versions are on [rubygems.org](https://rubygems.org/gems/htmseek-obsidian), and [CHANGELOG.md](CHANGELOG.md) says what each brought. For one of them in place of this repository the line is `gem "htmseek-obsidian", "~> 0.4.0"`.

To run HTMseek without it, say so: `HTMSEEK_PLUGINS=plugins:-obsidian`. The word `plugins` stands for all that comes with HTMseek. Its manual has the rest, under *Managing > Plugins*.

## Settings

An administrator finds them in HTMseek under **Settings > Obsidian vaults**. Each can be set for one source as well.

| Setting | Default | |
|---|---|---|
| New notes each time | 200 | The others come with the next readings |
| Folders of templates | `Templates` | Their notes are not read. Obsidian's own settings are not read, so name the folder here if yours is called otherwise |
| Further properties | `none` | Keys beside `status`, `type`, `category` and `project` that the search narrows by; at most 20 |
| Largest file, in MB | 100 | Larger files are not read |

## Working on it

Clone it beside a checkout of HTMseek, and have HTMseek take the plugin from your folder and not from its bundle:

```sh
git clone https://github.com/MadBomber/htmseek.git
git clone https://github.com/MadBomber/htmseek-obsidian.git
cd htmseek
HTMSEEK_PLUGINS=plugins:../htmseek-obsidian bin/dev
```

`plugins` stands for all that comes with HTMseek, its folder `plugins/` and the plugin gems of its bundle, htmseek-files among them. A plugin in a folder is taken before the gem of the same name, so this is HTMseek as it is, with the vaults read by your checkout.

### Tests

The tests run inside HTMseek, with HTMseek's gems, as they use its contracts (`Htmseek::Contracts`). They are HTMseek's own tasks, run in its folder and given this one:

```sh
cd ../htmseek
bin/rails "htmseek:test:plugin[../htmseek-obsidian]"                        # this plugin's own tests; no database is needed
bin/rails "htmseek:test:source[obsidian,../htmseek-obsidian]"               # HTMseek's tests with this folder and htmseek-files as its only real plugins, and the above
bin/rubocop --config ../htmseek-obsidian/.rubocop.yml ../htmseek-obsidian   # HTMseek's RuboCop, in its style
```

In the owner's workspace the same three are `asgard test_check`, `asgard set_check` and `asgard rubocop_check`, run in this folder; `HTMSEEK_APP` names the checkout of HTMseek for them, and without it `../htmseek` is taken. They are in `.loki`, which belongs to that workspace and needs its shared task files, so it does nothing elsewhere. There is no Rakefile.

htmseek-files is taken from HTMseek's bundle, at the revision that its `Gemfile.lock` names. This repository's own `Gemfile` names it too, by its repository, for whoever runs `bundle install` here; the tests do not use that bundle.

To run this plugin's own tests with a checkout of htmseek-files instead, put its `lib` folder first where Ruby looks and start the tests directly. HTMseek's tasks cannot: they load HTMseek, with htmseek-files as its bundle has it.

```sh
cd ../htmseek
RUBYLIB=$PWD/lib:$PWD/../htmseek-files/lib bin/rails test ../htmseek-obsidian/test
```

The second needs HTMseek's test database. Set it up once, as HTMseek's README says, with a service name of your own so that no real data is touched:

```sh
cd ../htmseek
export HTMSEEK_SERVICE_NAME=htmseekobsidian
RAILS_ENV=test bin/rails db:test:prepare htmseek:database
```

One file by itself:

```sh
cd ../htmseek
bundle exec ruby -Ilib ../htmseek-obsidian/test/vault_test.rb
```

The tests read `test/vault`, a made-up vault, and vaults of their own below the system's temporary folder. That HTMseek does not start with this plugin and without htmseek-files is tested in `test/installed/`, with the other tests of HTMseek with this plugin installed: a collection of two vaults and a website. Each file there begins with a guard: in a run of this plugin's own tests it is one skipped test, which says so, and it asks for no database. The set runs them.

CI checks HTMseek out at `develop` beside this repository and runs the same three commands, the second without HTMseek's tests in a browser (`HTMSEEK_BROWSER_TESTS=no`): they test nothing of this plugin, and a runner without a graphics card is slow to draw the Graph tab. It runs for every pull request and every push to `main`, once a week, and when it is started by hand, then against any branch of HTMseek (`htmseek_ref`).

## Changing it

HTMseek's `Gemfile.lock` names one revision of this gem; `main` may be ahead of it. A change that needs a change of HTMseek too is proved by starting CI by hand against HTMseek's branch, and is merged here first. HTMseek's manual says how, under *Writing a plugin > The gem*.

A change that needs a change of htmseek-files goes the same way with one step more: htmseek-files is merged first, then HTMseek takes its new revision (`bundle update htmseek-files`), then this gem.

Raise `Htmseek::Obsidian::VERSION` when a change lets the plugin read notes that it refused before: only another version number makes the sources ask for those again. A new revision with the same number does not.

## Releasing

A release is `asgard release` in the owner's workspace, on `main`: every quality gate, the package in `pkg/`, the tag `v<version>`, and the push to rubygems.org. `htmseek-files` is released before it, as this gem depends on it.
HTMseek's manual has the whole procedure and what HTMseek's `Gemfile` does afterwards, under *Writing a plugin > The gem*.

## Licence

MIT, see [LICENSE](LICENSE).
