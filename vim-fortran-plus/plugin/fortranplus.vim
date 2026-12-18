" vim-fortran-plus - commands
" Maintainer: Alberto Luigi Bacci
" License:    MIT

if exists('g:loaded_fortran_plus')
  finish
endif
let g:loaded_fortran_plus = 1

" Rescan the current buffer for function definitions and recolor them.
command! -bar FortranPlusRefresh call fortranplus#Refresh()

" Run ctags in the current directory to (re)build the tags file.
command! -bar FortranPlusTags call fortranplus#MakeTags()
