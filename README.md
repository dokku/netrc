# netrc

Utility that allows users to manage netrc files.

## Downloading

See Github Releases for prebuilt Linux and MacOS binaries, as well as Debian packages.

OS packages are also available via [packagecloud](https://packagecloud.io/dokku/dokku).

## Usage

```text
USAGE
  netrc <command> [flags]

COMMANDS
  completion    Print or install the shell completion script
  examples      Show examples for every command
  get           Get an entry from the .netrc file
  list          List machines in the .netrc file
  lsp           Run a language server for netrc files over stdio
  macro-get     Print a macro from the .netrc file
  macro-list    List macros in the .netrc file
  macro-set     Set a macro in the .netrc file
  macro-unset   Unset a macro from the .netrc file
  rename        Rename an entry in the .netrc file
  set           Set an entry in the .netrc file
  unset         Unset an entry from the .netrc file
  version       Return the version of the binary

OPTIONS
  -h, --help      show help for the app or a command
  -v, --version   show the version

Run 'netrc help <command>' or 'netrc <command> --help' for more information on a command.
```

### get

```text
netrc get <name> [--field login|password|account ...] [--format=text|json|shell] [--netrc-file PATH]
```

By default `get` prints `login:password` for back-compatibility:

```console
$ netrc get github.com
username:longpassword
```

Pass `--field` (repeatable) to select specific fields. With a single field, only the value is printed:

```console
$ netrc get github.com --field password
longpassword
```

Multiple `--field` flags emit one `key=value` per line in the order supplied:

```console
$ netrc get github.com --field login --field password
login=username
password=longpassword
```

Use `--format json` for machine-readable output:

```console
$ netrc get github.com --field login --field password --format json
{
  "login": "username",
  "password": "longpassword"
}
```

Use `--format shell` to emit `eval`-safe assignments (single-quote escaped):

```console
$ eval "$(netrc get github.com --format shell)"
$ echo "$login $password"
username longpassword
```

### set

```text
netrc set <name> <login> <password> [account] [--netrc-file PATH]
netrc set <name> [--login VALUE] [--password VALUE] [--account VALUE] [--netrc-file PATH]
```

Creates or updates an entry. Passing `account` is optional. With no `--netrc-file` flag, `$NETRC` is consulted, then `~/.netrc`; the file is created with `0600` permissions if it does not exist.

```text
netrc set github.com username longpassword
```

Pass `--stdin` to read the password from standard input instead of as a positional argument. This keeps the password out of shell history and `ps` output:

```text
echo "$PW" | netrc set github.com username --stdin
```

With `--stdin`, the password positional is omitted - the form is `netrc set <name> <login> --stdin [account]`. A trailing newline on stdin is stripped; empty stdin is rejected.

To update a single field on an existing entry without re-supplying the others, pass `--login`, `--password`, or `--account`. When any of those flags is supplied, only the machine name is taken positionally and unspecified fields are preserved:

```text
netrc set github.com --password newpassword
netrc set github.com --login newuser
netrc set github.com --account ""           # clears the account field
```

`--password` and `--stdin` are mutually exclusive. Empty values are allowed and are written as `""`, so a new entry can be created without a login or password. `--account ""` removes the account line.

### rename

```text
netrc rename <old-name> <new-name> [--force] [--netrc-file PATH]
```

Renames a machine in place, keeping its fields (`login`, `password`, `account`), comments and position in the file. This avoids the `unset` + `set` workaround, which forces the caller to know and re-supply every field.

```text
netrc rename old.example.com new.example.com
```

The command exits with an error if the source machine does not exist, or if the destination machine already exists. Pass `--force` to overwrite an existing destination; a warning is printed to stderr when this happens so the destructive overwrite is visible.

```text
netrc rename old.example.com new.example.com --force
```

When `<old-name>` and `<new-name>` are equal the command is a no-op and the file is left untouched.

### default block

`.netrc` supports a `default` block that acts as a fallback for any machine not explicitly listed. All commands accept the literal name `default` as a target, and `list` exposes it via `--include-default`.

```text
netrc get default
netrc set default --login user --password pw
netrc rename default new-name
netrc rename old-name default
netrc unset default
netrc list --include-default
```

`default` is reserved by the file format and cannot be used as a regular `machine` name; the parser would interpret it as the default block.

### macros

`.netrc` files can define ftp macros with `macdef`. A macro's body starts on the line after `macdef <name>` and ends at the first empty line.

```text
netrc macro-list [--format=text|json] [--netrc-file PATH]
netrc macro-get <name> [--netrc-file PATH]
netrc macro-set <name> [body] [--stdin] [--netrc-file PATH]
netrc macro-unset <name> [--netrc-file PATH]
```

`macro-set` adds a macro or replaces the body of an existing one. Pass a multi-line body with `--stdin`:

```console
$ printf 'binary\nput file.tar\n' | netrc macro-set upload --stdin
$ netrc macro-get upload
binary
put file.tar
```

A body cannot contain an empty line, since that would end the macro early.

### file format

Files are parsed the way curl reads them, using [go-netrc](https://github.com/dokku/go-netrc). Keywords are case-insensitive, `login` and `password` always take the next token as their value (so `password #secret` is a password, not a comment), values with spaces can be quoted (`password "two words"`), and machine names match case-insensitively. Edits keep the rest of the file, including comments and formatting, unchanged.

### lsp

```text
netrc lsp
```

Runs a language server for netrc files over stdin and stdout, for editors that support the Language Server Protocol. It offers diagnostics with quick fixes, refactorings, completion, hover, signature help, go to definition, references, highlights, rename, document and workspace symbols, folding, selection ranges, semantic highlighting, inlay hints, document links, and document, range and on-type formatting. See [go-netrc](https://github.com/dokku/go-netrc#language-server) for details.

Any editor whose language client can start a command over stdio can use it. The `netrc` binary must be on the editor's `PATH`. Configuration for some popular editors follows.

#### Neovim

Neovim detects `.netrc` files as the `netrc` filetype. On Neovim 0.11 and later, add this to `init.lua`:

```lua
vim.lsp.config("netrc", { cmd = { "netrc", "lsp" }, filetypes = { "netrc" } })
vim.lsp.enable("netrc")
```

#### Vim

Vim detects `.netrc` files as the `netrc` filetype. With [vim-lsp](https://github.com/prabirshrestha/vim-lsp):

```vim
if executable('netrc')
  au User lsp_setup call lsp#register_server({
    \ 'name': 'netrc',
    \ 'cmd': {server_info->['netrc', 'lsp']},
    \ 'allowlist': ['netrc'],
    \ })
endif
```

With [yegappan/lsp](https://github.com/yegappan/lsp):

```vim
call LspAddServer([#{name: 'netrc', filetype: ['netrc'], path: 'netrc', args: ['lsp']}])
```

With [coc.nvim](https://github.com/neoclide/coc.nvim), in `coc-settings.json`:

```json
{
  "languageserver": {
    "netrc": {
      "command": "netrc",
      "args": ["lsp"],
      "filetypes": ["netrc"]
    }
  }
}
```

#### Emacs

Emacs has no major mode for netrc files, so define one first:

```elisp
(define-derived-mode netrc-mode prog-mode "netrc")
(add-to-list 'auto-mode-alist '("/[._]netrc\\'" . netrc-mode))
```

With Eglot, which ships with Emacs 29 and later:

```elisp
(with-eval-after-load 'eglot
  (add-to-list 'eglot-server-programs '(netrc-mode "netrc" "lsp")))
(add-hook 'netrc-mode-hook #'eglot-ensure)
```

With [lsp-mode](https://github.com/emacs-lsp/lsp-mode):

```elisp
(with-eval-after-load 'lsp-mode
  (add-to-list 'lsp-language-id-configuration '(netrc-mode . "netrc"))
  (lsp-register-client
   (make-lsp-client :new-connection (lsp-stdio-connection '("netrc" "lsp"))
                    :activation-fn (lsp-activate-on "netrc")
                    :server-id 'netrc)))
(add-hook 'netrc-mode-hook #'lsp-deferred)
```

#### Helix

Add this to `~/.config/helix/languages.toml`:

```toml
[language-server.netrc]
command = "netrc"
args = ["lsp"]

[[language]]
name = "netrc"
scope = "source.netrc"
file-types = [{ glob = ".netrc" }, { glob = "_netrc" }]
comment-token = "#"
language-servers = ["netrc"]
```

#### JetBrains IDEs

Install the [LSP4IJ](https://plugins.jetbrains.com/plugin/23257-lsp4ij) plugin. Then, under Languages & Frameworks > Language Servers, add a new server with the command `netrc lsp`, and on its Mappings tab add a file name pattern for `.netrc`.

#### Kate

Copy [`editors/kate/netrc.xml`](editors/kate/netrc.xml) into the `org.kde.syntax-highlighting/syntax` folder in your data directory (`~/.local/share` on Linux, `~/Library/Application Support` on macOS, `%LOCALAPPDATA%` on Windows) and restart Kate. Then, under Settings > Configure Kate > LSP Client > User Server Settings, add:

```json
{
  "servers": {
    "netrc": {
      "command": ["netrc", "lsp"],
      "highlightingModeRegex": "^netrc$"
    }
  }
}
```

#### Sublime Text

Copy [`editors/sublime-text/netrc.sublime-syntax`](editors/sublime-text/netrc.sublime-syntax) into your `Packages/User` folder (Preferences > Browse Packages). Install the [LSP](https://packagecontrol.io/packages/LSP) package, then under Preferences > Package Settings > LSP > Settings add:

```json
{
  "clients": {
    "netrc": {
      "enabled": true,
      "command": ["netrc", "lsp"],
      "selector": "source.netrc"
    }
  }
}
```
