" vim-fortran-plus - additions loaded after Vim's own syntax/fortran.vim
" Maintainer: Alberto Luigi Bacci
" License:    MIT

if exists('b:fortran_plus_loaded')
  finish
endif
let b:fortran_plus_loaded = 1

" Fortran is case insensitive (the standard syntax file sets this too).
syntax case ignore

call fortranplus#Refresh()

" Keep the list of functions up to date when the file is saved.
augroup fortran_plus_buffer
  autocmd! * <buffer>
  autocmd BufWritePost <buffer> call fortranplus#Refresh()
augroup END

" Own group, linked to Function by default: recolor it with
"   highlight fortranPlusFunc guifg=... ctermfg=...
highlight default link fortranPlusFunc Function
