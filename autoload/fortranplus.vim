" vim-fortran-plus - extra highlighting on top of Vim's syntax/fortran.vim
" Maintainer: Alberto Luigi Bacci
" License:    MIT

let s:save_cpo = &cpo
set cpo&vim

" Pattern for a function definition line. Captures the function name.
" Handles prefixes such as: pure, elemental, recursive, impure, module,
" real(8), real(kind=dp), character(len=*), type(foo), double precision,
" and one level of nested parentheses, e.g. real(selected_real_kind(15)).
let s:paren = '([^()]*\%(([^()]*)[^()]*\)*)'
let s:prefix = '\%(\a\w*\%(\s*' . s:paren . '\)\=\s\+\)*'
let s:func_def = '\c^\s*' . s:prefix . 'function\s\+\(\a\w*\)'

" Fortran source file extensions (used to filter the tags file, which may
" also contain functions of other languages, e.g. C).
let s:fortran_ext = '\c\.\%(f\|for\|ftn\|fpp\|f77\|f90\|f95\|f03\|f08\|f18\)$'

function! s:Opt(name, default) abort
  return get(b:, a:name, get(g:, a:name, a:default))
endfunction

" Return the (lowercase) names of all functions defined in buffer {bufnr}.
function! fortranplus#FunctionNames(bufnr) abort
  let names = {}
  for line in getbufline(a:bufnr, 1, '$')
    let m = matchlist(line, s:func_def)
    if !empty(m)
      let names[tolower(m[1])] = 1
    endif
  endfor
  return sort(keys(names))
endfunction

" Return the (lowercase) names of the Fortran functions found in the tags
" file(s) of the 'tags' option. Empty list if there is no tags file.
function! fortranplus#TagFunctionNames() abort
  let names = {}
  try
    let tags = taglist('^\a\w*$')
  catch
    return []
  endtry
  for t in tags
    if (t.kind ==# 'f' || t.kind ==# 'function') && t.filename =~ s:fortran_ext
      let names[tolower(t.name)] = 1
    endif
  endfor
  return sort(keys(names))
endfunction

" (Re)define the highlighting of user functions for the current buffer.
function! fortranplus#Refresh() abort
  silent! syntax clear fortranPlusFunc
  if !s:Opt('fortran_plus_functions', 1)
    return
  endif
  let names = {}
  for n in fortranplus#FunctionNames(bufnr('%'))
    let names[n] = 1
  endfor
  if s:Opt('fortran_plus_use_tags', 1)
    for n in fortranplus#TagFunctionNames()
      let names[n] = 1
    endfor
  endif
  let list = sort(keys(names))
  " 'syntax keyword' accepts many words at once; split to keep lines short.
  let i = 0
  while i < len(list)
    execute 'syntax keyword fortranPlusFunc ' . join(list[i : i + 99])
    let i += 100
  endwhile
endfunction

" Generate the tags file with ctags in the current directory, then refresh.
function! fortranplus#MakeTags() abort
  let cmd = s:Opt('fortran_plus_ctags_cmd', 'ctags -R --languages=Fortran .')
  let out = system(cmd)
  if v:shell_error
    echohl ErrorMsg | echomsg 'fortran-plus: ' . cmd . ' failed: ' . out | echohl None
    return
  endif
  call fortranplus#Refresh()
  echomsg 'fortran-plus: tags generated in ' . getcwd()
endfunction

let &cpo = s:save_cpo
unlet s:save_cpo
