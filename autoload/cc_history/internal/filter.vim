scriptencoding utf-8

let s:save_cpo = &cpo
set cpo&vim

function! cc_history#internal#filter#apply(entries, opts) abort
  let filtered = a:entries

  if has_key(a:opts, 'keyword') && !empty(a:opts.keyword)
    let filtered = filter(filtered, 's:match_keyword(v:val, a:opts.keyword)')
  endif

  return filtered
endfunction

function! s:match_keyword(entry, keyword) abort
  let content_lower = tolower(a:entry.content)
  let keyword_lower = tolower(a:keyword)
  return stridx(content_lower, keyword_lower) >= 0
endfunction

let &cpo = s:save_cpo
unlet s:save_cpo
