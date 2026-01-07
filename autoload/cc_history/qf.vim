scriptencoding utf-8

scriptencoding utf-8

let s:save_cpo = &cpoptions
set cpoptions&vim

function! cc_history#qf#populate(entries, opts) abort
  let qf_list = []

  for entry in a:entries
    call add(qf_list, s:format_qf_item(entry, a:opts))
  endfor

  " Set quickfixtextfunc in setqflist options (Vim 8.2.0590+ / Neovim 0.5+)
  " Use context to identify cc-history quickfix (survives vim-qf :Keep operations)
  let opts = {
        \ 'title': 'Claude Code History',
        \ 'context': {'cc_history': 1}
        \ }
  if has('patch-8.2.0590') || has('nvim-0.5.0')
    let opts.quickfixtextfunc = 'cc_history#qf#textfunc'
  endif
  
  call cc_history#compat#setqflist(qf_list, 'r', opts)
  let qf_height = get(g:, 'cc_history_qf_height', 10)
  execute 'copen ' . qf_height

  setlocal noswapfile
  setlocal nomodifiable
  setlocal readonly

  " Setup autocommand to maintain settings after vim-qf operations
  augroup CCHistoryQF
    autocmd!
    autocmd BufEnter <buffer> call s:restore_qf_settings()
    " Reopen quickfix window after vim-qf :Keep/:Reject operations
    autocmd QuickFixCmdPost cgetexpr,caddexpr call s:reopen_if_cc_history()
  augroup END

  call s:setup_mappings()
endfunction

function! s:reopen_if_cc_history() abort
  " Check if the quickfix list is cc-history's
  let qf_info = getqflist({'context': 1})
  let context = get(qf_info, 'context', {})
  
  if type(context) ==# type({}) && get(context, 'cc_history', 0)
    " Reopen quickfix window with configured height
    let qf_height = get(g:, 'cc_history_qf_height', 10)
    execute 'copen ' . qf_height
    call s:restore_qf_settings()
  endif
endfunction

function! s:restore_qf_settings() abort
  if &filetype !=# 'qf'
    return
  endif

  " Check if current quickfix is cc-history's
  " Method 1: Check context (may be lost after vim-qf operations)
  let qf_info = getqflist({'context': 1, 'items': 1, 'id': 0})
  let context = get(qf_info, 'context', {})
  let items = get(qf_info, 'items', [])
  
  " Method 2: Check if any item has our user_data (more reliable)
  let is_cc_history = 0
  if type(context) ==# type({}) && get(context, 'cc_history', 0)
    let is_cc_history = 1
  elseif !empty(items)
    " Check first item for user_data
    for item in items[:2]  " Check first 3 items
      if has_key(item, 'user_data') && !empty(item.user_data)
        try
          let entry = json_decode(item.user_data)
          if has_key(entry, 'content') && has_key(entry, 'timestamp')
            let is_cc_history = 1
            break
          endif
        catch
        endtry
      endif
    endfor
  endif
  
  if is_cc_history
    " Restore context if lost
    if !(type(context) ==# type({}) && get(context, 'cc_history', 0))
      call setqflist([], 'a', {'context': {'cc_history': 1}})
    endif
    
    " Restore quickfixtextfunc if it was lost
    if has('patch-8.2.0590') || has('nvim-0.5.0')
      call setqflist([], 'a', {'quickfixtextfunc': 'cc_history#qf#textfunc'})
    endif
    
    call s:setup_mappings()
  endif
endfunction

function! s:setup_mappings() abort
  if &filetype !=# 'qf'
    return
  endif

  if get(g:, 'cc_history_no_default_mappings', 0)
    return
  endif

  nnoremap <buffer> <silent> <CR> :call <SID>insert_to_buffer()<CR>
  nnoremap <buffer> <silent> yy :call <SID>yank_to_clipboard()<CR>
  nnoremap <buffer> <silent> p :call <SID>preview_full()<CR>
endfunction

function! s:insert_to_buffer() abort
  let item = s:get_current_qf_item()
  if empty(item)
    return
  endif

  cclose

  call cc_history#internal#insert#at_cursor(item.content)
endfunction

function! s:yank_to_clipboard() abort
  let item = s:get_current_qf_item()
  if empty(item)
    return
  endif

  call cc_history#compat#copy_to_clipboard(item.content)
endfunction

function! s:preview_full() abort
  let item = s:get_current_qf_item()
  if empty(item)
    return
  endif

  let bufnr = bufnr('__cc_history_preview__', 1)
  call setbufvar(bufnr, '&buftype', 'nofile')
  call setbufvar(bufnr, '&bufhidden', 'hide')
  call setbufvar(bufnr, '&swapfile', 0)

  call setbufline(bufnr, 1, split(item.content, "\n"))

  call setbufvar(bufnr, '&modifiable', 0)

  execute 'pedit __cc_history_preview__'
endfunction

function! s:get_current_qf_item() abort
  let qf_list = getqflist()
  let idx = line('.') - 1

  if idx < 0 || idx >= len(qf_list)
    return {}
  endif

  let qf_item = qf_list[idx]

  if !has_key(qf_item, 'user_data') || empty(qf_item.user_data)
    return {}
  endif

  try
    let entry = json_decode(qf_item.user_data)
    return entry
  catch
    return {}
  endtry
endfunction

function! s:format_qf_item(entry, opts) abort
  let date_str = cc_history#internal#format#timestamp(a:entry.timestamp)
  let maxlen = get(g:, 'cc_history_max_content_length', 300)
  let content = cc_history#internal#format#oneline(a:entry.content, maxlen)

  if !has_key(a:opts, 'project') || empty(a:opts.project)
    let project = cc_history#internal#format#project_name(a:entry.filepath)
    let text = printf('%s | %s | %s', date_str, project, content)
  else
    let text = printf('%s | %s', date_str, content)
  endif

  " Use '[History]' as filename (hidden by quickfixtextfunc on newer Vim)
  return {
        \ 'filename': '[History]',
        \ 'text': text,
        \ 'user_data': json_encode(a:entry)
        \ }
endfunction

" Quickfix display function (hides [History] filename prefix)
" Only applies when quickfixtextfunc is available (Vim 8.2.0590+ / Neovim 0.5+)
" Returns only the text portion, Vim automatically adds line numbers
function! cc_history#qf#textfunc(info) abort
  let qf = getqflist({'id': a:info.id, 'items': 1, 'context': 1})
  let items = get(qf, 'items', [])
  let context = get(qf, 'context', {})

  " Only format cc-history quickfix (identified by context), leave others untouched
  if type(context) !=# type({}) || !get(context, 'cc_history', 0)
    return map(items[a:info.start_idx - 1 : a:info.end_idx - 1], 'get(v:val, "text", "")')
  endif

  let out = []
  let start = a:info.start_idx - 1
  let end_  = a:info.end_idx - 1

  for i in range(start, end_)
    if i < 0 || i >= len(items)
      call add(out, '')
      continue
    endif
    call add(out, get(items[i], 'text', ''))
  endfor

  return out
endfunction

let &cpoptions = s:save_cpo
unlet s:save_cpo
