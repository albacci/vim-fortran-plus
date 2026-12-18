# vim-fortran-plus

Extra highlighting for Fortran in Vim, **on top of** Vim's own `syntax/fortran.vim` (it does not replace it).

## Why

The standard syntax file colors a subroutine name after `call`, but a function call such as `y = f(x)` looks exactly like an array access `y = arr(x)`, so it stays uncolored.

vim-fortran-plus finds your function definitions and highlights every use of those names in the code (not in comments or strings):

- functions defined **in the current file** (scanned directly, no external tools);
- functions defined **anywhere in the project**, read from a [ctags](https://ctags.io/) `tags` file (enabled by default).

```text
use epics_utils                    ! pv_epiks_name is defined there
...
x = area(r) + arr(2)               ! area -> highlighted, arr -> unchanged
n = pv_epiks_name('a', 'b')        ! highlighted thanks to the tags file
```

Recognized definitions include prefixes like `pure`, `elemental`, `recursive`, `module`, `real(8)`, `character(len=32)`, `type(foo)`, `real(selected_real_kind(15))`.

## Installation

With [vim-plug](https://github.com/junegunn/vim-plug):

```vim
Plug 'USERNAME/vim-fortran-plus'
```

With Vim's built-in packages:

```sh
git clone https://github.com/USERNAME/vim-fortran-plus ~/.vim/pack/plugins/start/vim-fortran-plus
```

(on Windows use `~/vimfiles/pack/plugins/start/`)

Requires `filetype plugin on` and `syntax on`.

### ctags (optional, recommended)

Project-wide highlighting needs [Universal Ctags](https://ctags.io/) and a `tags` file. Without them the plugin still works, using only the functions of the current file.

Create or update the `tags` file from Vim, in the project directory:

```vim
:FortranPlusTags
```

After that, the tags file is **updated automatically on every save**: ctags runs in the background, in the directory of the tags file, and the colors are refreshed when it finishes. No other plugin is needed.

The automatic update only acts on projects that already have a tags file, so it never creates tags files in unexpected places.

## Options

```vim
let g:fortran_plus_functions = 0   " disable function highlighting      (default: 1)
let g:fortran_plus_use_tags  = 0   " ignore the tags file (no ctags)     (default: 1)
let g:fortran_plus_autotags  = 0   " don't regenerate tags on save       (default: 1)
let g:fortran_plus_ctags_cmd = 'ctags -R --languages=Fortran .'   " command run by :FortranPlusTags
```

## Commands

| Command | Action |
|---|---|
| `:FortranPlusRefresh` | rescan the buffer and the tags file (also done automatically on save) |
| `:FortranPlusTags` | run ctags in the current directory, then refresh (needed once per project) |

## Colors

Functions use the group `fortranPlusFunc`, linked to `Function` by default:

```vim
highlight fortranPlusFunc guifg=#d19a66 ctermfg=173
```

## Limitations

- Highlighting is by name: a variable with the same name as a function would be colored too.

See `:help fortran-plus` for details.

## License

MIT
