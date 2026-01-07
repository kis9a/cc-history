scriptencoding utf-8

let s:save_cpo = &cpoptions
set cpoptions&vim

function! cc_history#run(args) abort
  return cc_history#command#run(a:args)
endfunction

let &cpoptions = s:save_cpo
unlet s:save_cpo
