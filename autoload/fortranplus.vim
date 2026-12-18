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

" ctags command. The default also tags the functions declared in interface
" blocks (--kinds-Fortran=+P, Universal Ctags). If that option is not
" supported (e.g. Exuberant Ctags), fall back to the plain command.
let s:ctags_full  = 'ctags -R --languages=Fortran --kinds-Fortran=+P .'
let s:ctags_plain = 'ctags -R --languages=Fortran .'
let s:ctags_noproto = 0

function! s:CtagsCmd() abort
  if exists('b:fortran_plus_ctags_cmd') || exists('g:fortran_plus_ctags_cmd')
    return s:Opt('fortran_plus_ctags_cmd', s:ctags_plain)
  endif
  return s:ctags_noproto ? s:ctags_plain : s:ctags_full
endfunction

" Typed declaration with the EXTERNAL attribute, e.g.
"   integer, external :: c_func, other_func
"   real(8), external :: f
" A typed external is always a function (a subroutine has no type).
let s:types = '\%(integer\|real\|double\s*precision\|double\s*complex\|complex\|logical\|character\|type\s*(\)'
let s:ext_decl = '\c^\s*' . s:types . '[^!]*,\s*external\>[^!]*::\s*\zs[^!]*'

" Return the (lowercase) names of all functions defined or declared in
" buffer {bufnr}.
function! fortranplus#FunctionNames(bufnr) abort
  let names = {}
  for line in getbufline(a:bufnr, 1, '$')
    let m = matchlist(line, s:func_def)
    if !empty(m)
      let names[tolower(m[1])] = 1
      continue
    endif
    let list = matchstr(line, s:ext_decl)
    if !empty(list)
      for item in split(list, ',')
        let n = matchstr(item, '^\s*\zs\a\w*')
        if !empty(n)
          let names[tolower(n)] = 1
        endif
      endfor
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
    if t.filename !~ s:fortran_ext
      continue
    endif
    " f = function; P = prototype, i.e. a function declared in an interface
    " block (e.g. a C function with bind(C)): keep it only if it is a function.
    if t.kind ==# 'f' || t.kind ==# 'function'
          \ || ((t.kind ==# 'P' || t.kind ==# 'prototype') && t.cmd =~? '\<function\>')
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
  let cmd = s:CtagsCmd()
  let out = system(cmd)
  if v:shell_error && cmd ==# s:ctags_full
    let s:ctags_noproto = 1
    let cmd = s:ctags_plain
    let out = system(cmd)
  endif
  if v:shell_error
    echohl ErrorMsg | echomsg 'fortran-plus: ' . cmd . ' failed: ' . out | echohl None
    return
  endif
  call fortranplus#Refresh()
  echomsg 'fortran-plus: tags generated in ' . getcwd()
endfunction

" Called on save: if a tags file is already in use, regenerate it in its own
" directory, in the background when possible, then refresh the highlighting.
" Does nothing when there is no tags file, so it never creates tags files in
" unexpected places (run :FortranPlusTags once to opt in for a project).
function! fortranplus#AutoTags() abort
  if !s:Opt('fortran_plus_use_tags', 1) || !s:Opt('fortran_plus_autotags', 1)
    return
  endif
  let files = tagfiles()
  if empty(files)
    return
  endif
  let dir = fnamemodify(files[0], ':p:h')
  let cmd = s:CtagsCmd()
  let buf = bufnr('%')
  if exists('*job_start')
    if exists('s:job') && job_status(s:job) ==# 'run'
      return                      " a previous run is still going
    endif
    let s:job = job_start(cmd, {
          \ 'cwd': dir,
          \ 'in_io': 'null', 'out_io': 'null', 'err_io': 'null',
          \ 'exit_cb': {j, status -> s:AfterTags(buf, status, cmd)}})
  else
    " No job support: run synchronously from the tags directory.
    let save_cwd = getcwd()
    try
      execute 'lcd' fnameescape(dir)
      call system(cmd)
    finally
      execute 'lcd' fnameescape(save_cwd)
    endtry
    call s:AfterTags(buf, v:shell_error, cmd)
  endif
endfunction

function! s:AfterTags(buf, status, cmd) abort
  if bufnr('%') != a:buf
    return
  endif
  if a:status == 0
    call fortranplus#Refresh()
  elseif a:cmd ==# s:ctags_full
    " ctags without --kinds-Fortran support: retry with the plain command.
    let s:ctags_noproto = 1
    call fortranplus#AutoTags()
  endif
endfunction

let &cpo = s:save_cpo
unlet s:save_cpo
