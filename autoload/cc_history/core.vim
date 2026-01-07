scriptencoding utf-8

let s:save_cpo = &cpoptions
set cpoptions&vim

function! cc_history#core#run(opts) abort
  let entries = []
  let projects = cc_history#deps#fs#list_projects(a:opts)

  if empty(projects)
    let projects_root = get(g:, 'cc_history_projects_root', expand('~/.claude/projects'))
    call cc_history#compat#warn('cc-history: No projects found in ' . projects_root)
    return
  endif

  " Calculate target size for early exit (2x limit to account for filtering)
  " Disable early exit when keyword filter is active (to avoid missing matches)
  if has_key(a:opts, 'keyword') && !empty(a:opts.keyword)
    let target_size = 0
  else
    let target_size = has_key(a:opts, 'limit') && a:opts.limit > 0 ? a:opts.limit * 2 : 0
  endif

  for project_dir in projects
    " Use sorted sessions (newest first) for better early exit behavior
    let sessions = cc_history#deps#fs#list_sessions_sorted(project_dir)

    for session_file in sessions
      let session_entries = cc_history#internal#jsonl#parse_file(session_file, a:opts)
      call extend(entries, session_entries)

      " Early exit when we've collected enough entries
      if target_size > 0 && len(entries) >= target_size
        break
      endif
    endfor

    " Break outer loop if we have enough entries
    if target_size > 0 && len(entries) >= target_size
      break
    endif
  endfor

  if empty(entries)
    call cc_history#compat#warn('cc-history: No user messages found')
    return
  endif

  let filtered = cc_history#internal#filter#apply(entries, a:opts)

  if empty(filtered)
    call cc_history#compat#warn('cc-history: No entries match filters')
    return
  endif

  call sort(filtered, function('s:compare_by_timestamp'))

  if has_key(a:opts, 'limit') && a:opts.limit > 0
    let filtered = filtered[0 : a:opts.limit - 1]
  endif

  if get(a:opts, 'use_fzf', 0)
    call cc_history#deps#fzf#run(filtered, a:opts)
  else
    call cc_history#qf#populate(filtered, a:opts)
  endif
endfunction

function! s:compare_by_timestamp(a, b) abort
  if a:a.timestamp < a:b.timestamp
    return 1
  elseif a:a.timestamp > a:b.timestamp
    return -1
  else
    return 0
  endif
endfunction

let &cpoptions = s:save_cpo
unlet s:save_cpo
