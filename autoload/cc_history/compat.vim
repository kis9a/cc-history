scriptencoding utf-8

let s:save_cpo = &cpoptions
set cpoptions&vim

let s:NVIM_LOG_LEVEL_INFO = 1
let s:NVIM_LOG_LEVEL_WARN = 2
let s:NVIM_LOG_LEVEL_ERROR = 3

function! cc_history#compat#warn(msg) abort
  if exists('*nvim_notify')
    call nvim_notify(a:msg, s:NVIM_LOG_LEVEL_WARN, {})
  else
    echohl WarningMsg
    echom a:msg
    echohl None
  endif
endfunction

function! cc_history#compat#error(msg) abort
  if exists('*nvim_notify')
    call nvim_notify(a:msg, s:NVIM_LOG_LEVEL_ERROR, {})
  else
    echohl ErrorMsg
    echom a:msg
    echohl None
  endif
endfunction

function! cc_history#compat#copy_to_clipboard(text) abort
  if has('clipboard') || has('unnamedplus')
    try
      let @+ = a:text
      call cc_history#compat#info('Copied to system clipboard (@+)')
      return
    catch
      call cc_history#compat#warn('System clipboard (@+) unavailable: ' . v:exception)
    endtry
  endif

  let @" = a:text
  call cc_history#compat#info('Copied to unnamed register (@") - system clipboard unavailable')
endfunction

function! cc_history#compat#info(msg) abort
  if exists('*nvim_notify')
    call nvim_notify(a:msg, s:NVIM_LOG_LEVEL_INFO, {})
  else
    echom a:msg
  endif
endfunction

function! cc_history#compat#setqflist(list, action, what) abort
  if has('patch-8.0.1389') || has('nvim-0.2.0')
    let what_dict = extend({'items': a:list}, a:what)
    call setqflist([], a:action, what_dict)
  else
    call setqflist(a:list, a:action)
    try
      call setqflist([], 'a', a:what)
    catch /^Vim\%((\a\+)\)\=:E/
    endtry
  endif
endfunction

let &cpoptions = s:save_cpo
unlet s:save_cpo
