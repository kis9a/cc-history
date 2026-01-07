scriptencoding utf-8

let s:save_cpo = &cpo
set cpo&vim

function! cc_history#deps#fs#list_projects(opts) abort
  let root = get(g:, 'cc_history_projects_root', expand('~/.claude/projects'))

  if !isdirectory(root)
    call cc_history#compat#warn('cc_history: projects root not found: ' . root)
    return []
  endif

  let all_dirs = globpath(root, '*', 0, 1)
  let project_dirs = filter(all_dirs, 'isdirectory(v:val)')

  if has_key(a:opts, 'project')
    " Use exact match to prevent partial matches (e.g., avoid matching
    " '-Users-...-cc-history-demo' when searching for '-Users-...-cc-history')
    let filtered_dirs = filter(copy(project_dirs), 'fnamemodify(v:val, ":t") ==# a:opts.project')

    if has_key(a:opts, 'project_explicit') && a:opts.project_explicit && empty(filtered_dirs)
      call cc_history#compat#error('cc_history: project not found: ' . a:opts.project)
      return []
    endif

    let project_dirs = filtered_dirs
  endif

  return project_dirs
endfunction

function! cc_history#deps#fs#list_sessions(project_dir) abort
  if !isdirectory(a:project_dir)
    return []
  endif

  let jsonl_files = globpath(a:project_dir, '**/*.jsonl', 0, 1)
  return filter(jsonl_files, 'filereadable(v:val)')
endfunction

function! cc_history#deps#fs#list_sessions_sorted(project_dir) abort
  if !isdirectory(a:project_dir)
    return []
  endif

  let sessions = cc_history#deps#fs#list_sessions(a:project_dir)

  " Create list of [mtime, path] pairs
  let sessions_with_mtime = []
  for session in sessions
    let mtime = getftime(session)
    call add(sessions_with_mtime, [mtime, session])
  endfor

  " Sort by mtime (newest first)
  call sort(sessions_with_mtime, function('s:compare_by_mtime'))

  " Return just the paths
  return map(sessions_with_mtime, 'v:val[1]')
endfunction

function! s:compare_by_mtime(a, b) abort
  if a:a[0] < a:b[0]
    return 1
  elseif a:a[0] > a:b[0]
    return -1
  else
    return 0
  endif
endfunction

let &cpo = s:save_cpo
unlet s:save_cpo
