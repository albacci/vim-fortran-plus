" vim-fortran-plus - additions loaded after Vim's own syntax/fortran.vim
" Maintainer: Alberto Luigi Bacci
" License:    MIT

" No 'already loaded' guard here: Vim clears all syntax items whenever the
" syntax is reloaded (:syntax enable, :e, :set syntax=...), so this file must
" run again every time to redefine them.

" Fortran is case insensitive (the standard syntax file sets this too).
syntax case ignore

call fortranplus#Refresh()

" Keep the list of functions (and the tags file, if any) up to date on save.
augroup fortran_plus_buffer
  autocmd! * <buffer>
  autocmd BufWritePost <buffer> call fortranplus#Refresh() | call fortranplus#AutoTags()
augroup END

" Own group, linked to Function by default: recolor it with
"   highlight fortranPlusFunc guifg=... ctermfg=...
highlight default link fortranPlusFunc Function
