scriptencoding utf-8

let s:save_cpo = &cpoptions
set cpoptions&vim

function! s:cleanup_dir(dir) abort
  if !empty(a:dir) && isdirectory(a:dir)
    call delete(a:dir, 'rf')
  endif
endfunction

function! cc_history#deps#fzf#available() abort
  return exists('*fzf#run') && executable('fzf')
endfunction

function! cc_history#deps#fzf#run(entries, opts) abort
  if !cc_history#deps#fzf#available()
    call cc_history#compat#warn('fzf not available, falling back to quickfix')
    call cc_history#qf#populate(a:entries, a:opts)
    return
  endif

  let s:entry_map = {}
  let source = []
  let idx = 0

  let tempdir = tempname()
  call mkdir(tempdir, 'p')

  " Create single store file for all entries
  let store_file = tempdir . '/store.txt'
  let store_lines = []

  " Get max_preview once (used for preview_end calculation)
  let max_preview = get(g:, 'cc_history_fzf_preview_max_lines', 200)

  for entry in a:entries
    let id = idx
    let display = s:format_display(entry, a:opts)

    let s:entry_map[id] = entry

    " Track line range in store file (1-based)
    let start_lnum = len(store_lines) + 1
    call extend(store_lines, split(entry.content, "\n", 1))
    let end_lnum = len(store_lines)

    " Calculate preview_end (capped by max_preview)
    let preview_end = min([end_lnum, start_lnum + max_preview - 1])

    " Embed id, start, preview_end, display (tab-separated)
    call add(source, id . "\t" . start_lnum . "\t" . preview_end . "\t" . display)

    let idx += 1
  endfor

  " Write store file once
  call writefile(store_lines, store_file)

  " Build fzf options (use list format to avoid parsing issues)
  let opts_list = [
        \ '--multi',
        \ '--ansi',
        \ '--prompt', 'CCHistory> ',
        \ '--delimiter', "\t",
        \ '--with-nth', '4..'
        \ ]

  " Add preview if enabled and dependencies available
  if get(g:, 'cc_history_fzf_preview', 1)
        \ && executable('sh')
        \ && executable('sed')

    let preview_window = get(g:, 'cc_history_fzf_preview_window', 'down:50%:wrap')

    " Preview command: sed extracts range (already capped by preview_end)
    " $1=store_file, $2=start_line, $3=preview_end
    let preview_cmd = printf(
          \ "sh -c 'sed -n \"$2,$3p\" \"$1\" 2>/dev/null' sh %s {2} {3}",
          \ shellescape(store_file)
          \ )

    call extend(opts_list, ['--preview-window', preview_window, '--preview', preview_cmd])
  endif

  " Add user-defined bindings from dictionary
  let binds = get(g:, 'cc_history_fzf_bindings', {'ctrl-q': 'select-all+accept'})
  for key in sort(keys(binds))
    let action = binds[key]
    if type(action) == type('') && !empty(action)
      call extend(opts_list, ['--bind', key . ':' . action])
    endif
  endfor

  let spec = {
        \ 'source': source,
        \ 'sink*': function('s:fzf_sink', [a:opts]),
        \ 'options': opts_list
        \ }

  " Cleanup tempdir when fzf exits (called regardless of selection/cancel/ESC)
  let spec.exit = {status -> s:cleanup_dir(tempdir)}

  call fzf#run(fzf#wrap(spec))
endfunction

function! s:format_display(entry, opts) abort
  let date_str = cc_history#internal#format#timestamp(a:entry.timestamp)
  let maxlen = get(g:, 'cc_history_max_content_length', 300)
  let text = cc_history#internal#format#oneline(a:entry.content, maxlen)

  if !has_key(a:opts, 'project') || empty(a:opts.project)
    let project = cc_history#internal#format#project_name(a:entry.filepath)
    return printf('%s | %s | %s', date_str, project, text)
  else
    return printf('%s | %s', date_str, text)
  endif
endfunction

function! s:insert_to_buffer(entry) abort
  call cc_history#internal#insert#at_cursor(a:entry.content)
endfunction

function! s:fzf_sink(opts, selections) abort
  if empty(a:selections)
    return
  endif

  let selected = []
  for sel in a:selections
    let parts = split(sel, "\t")
    if len(parts) >= 4
      let id = str2nr(parts[0])
      if has_key(s:entry_map, id)
        call add(selected, s:entry_map[id])
      endif
    endif
  endfor

  if empty(selected)
    call cc_history#compat#warn('No valid selections')
    return
  endif

  if len(selected) == 1
    call s:insert_to_buffer(selected[0])
  else
    call cc_history#qf#populate(selected, a:opts)
  endif
endfunction

let &cpoptions = s:save_cpo
unlet s:save_cpo
