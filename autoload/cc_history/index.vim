scriptencoding utf-8

let s:save_cpo = &cpo
set cpo&vim

" Memory cache for index (persists within Vim session)
let s:index_cache = {}
let s:index_cache_built_at = 0


function! cc_history#index#build(max_lines) abort
  let index = {}
  let projects = cc_history#deps#fs#list_projects({})

  for project_dir in projects
    let result = s:extract_cwd_from_project(project_dir, a:max_lines)
    if !empty(result.cwd)
      let git_root = s:get_git_root(result.cwd)

      " P0-3: Skip if git_root is empty (prevents index[''] collision)
      if empty(git_root)
        continue
      endif

      let project_name = fnamemodify(project_dir, ':t')

      " Store all entries for the same git_root (no replacement)
      if !has_key(index, git_root)
        let index[git_root] = []
      endif

      call add(index[git_root], {
            \ 'project': project_name,
            \ 'cwd': result.cwd,
            \ 'hits': result.hits,
            \ 'mtime': result.mtime
            \ })
    endif
  endfor

  return index
endfunction

function! cc_history#index#get_project() abort
  let cwd = getcwd()
  let git_root = s:get_git_root(cwd)

  " P0-3: Return empty if git_root is empty
  if empty(git_root)
    return ''
  endif

  let now = localtime()
  let ttl = get(g:, 'cc_history_index_cache_ttl', 60)
  if !empty(s:index_cache) && (now - s:index_cache_built_at) < ttl
    let entries = get(s:index_cache, git_root, [])
    return s:select_best_project(entries, cwd)
  endif

  let index = cc_history#index#build(10)

  let s:index_cache = index
  let s:index_cache_built_at = now

  let entries = get(index, git_root, [])
  return s:select_best_project(entries, cwd)
endfunction

" Select best project from multiple entries for the same git_root
" Priority: 1) Exact cwd match, 2) hits/mtime fallback
function! s:select_best_project(entries, cwd) abort
  if empty(a:entries)
    return ''
  endif

  " Fast path: single entry
  if len(a:entries) == 1
    return a:entries[0].project
  endif

  " Normalize cwd for comparison
  let norm_cwd = s:norm_path(a:cwd)

  " Priority 1: Find exact match (most accurate)
  for entry in a:entries
    if s:norm_path(entry.cwd) ==# norm_cwd
      return entry.project
    endif
  endfor

  " Priority 2: Fall back to hits/mtime comparison
  " This ensures we never show parent directory's history when in a subdirectory
  call sort(a:entries, 's:compare_entries')
  return a:entries[0].project
endfunction

" Compare entries by hits (descending), then by mtime (descending)
function! s:compare_entries(a, b) abort
  if a:a.hits != a:b.hits
    return a:b.hits - a:a.hits
  endif
  return a:b.mtime - a:a.mtime
endfunction

function! s:extract_cwd_from_project(project_dir, max_lines) abort
  let sessions = cc_history#deps#fs#list_sessions(a:project_dir)

  let sessions_with_mtime = []
  for session_file in sessions
    call add(sessions_with_mtime, {
          \ 'path': session_file,
          \ 'mtime': getftime(session_file)
          \ })
  endfor
  call sort(sessions_with_mtime, {a, b -> b.mtime - a.mtime})

  let project_cwd_counts = {}
  let latest_mtime = 0

  for session_info in sessions_with_mtime
    let result = s:extract_cwd_from_file(session_info.path, a:max_lines)
    if !empty(result.cwd)
      let cwd = result.cwd
      let project_cwd_counts[cwd] = get(project_cwd_counts, cwd, 0) + result.hits
      let latest_mtime = max([latest_mtime, session_info.mtime])

      let total = 0
      let max_hits = 0
      for cnt in values(project_cwd_counts)
        let total += cnt
        let max_hits = max([max_hits, cnt])
      endfor
      if total >= 10 && max_hits * 2 > total
        break
      endif
    endif
  endfor

  let max_hits = 0
  let found_cwd = ''
  for [cwd, hits] in items(project_cwd_counts)
    if hits > max_hits
      let max_hits = hits
      let found_cwd = cwd
    endif
  endfor

  return {
        \ 'cwd': found_cwd,
        \ 'hits': max_hits,
        \ 'mtime': latest_mtime
        \ }
endfunction

" Extract cwd from JSONL file (reads last N lines, uses most frequent cwd)
" Returns: {cwd: string, hits: number}
" Only processes user messages, skips non-existent directories
function! s:extract_cwd_from_file(filepath, max_lines) abort
  if !filereadable(a:filepath)
    return {'cwd': '', 'hits': 0}
  endif

  " Use tail reading to get RECENT cwd (not stale one)
  let lines = cc_history#internal#io#read_tail_lines(a:filepath, a:max_lines)
  let cwd_counts = {}

  for line in lines
    try
      let obj = json_decode(line)

      " Type checks to prevent crashes on malformed data
      if type(obj) != type({})
        continue
      endif

      if !has_key(obj, 'message') || type(obj.message) != type({})
        continue
      endif

      " Only extract cwd from user messages (same as internal/jsonl.vim)
      if get(obj.message, 'role', '') ==# 'user'
            \ && has_key(obj, 'cwd') && type(obj.cwd) == type('') && !empty(obj.cwd)
        " Skip non-existent directories (deleted or stale entries)
        if !isdirectory(obj.cwd)
          continue
        endif
        let cwd = obj.cwd
        let cwd_counts[cwd] = get(cwd_counts, cwd, 0) + 1
      endif
    catch
      continue
    endtry
  endfor

  let max_cnt = 0
  let found_cwd = ''
  for [cwd, cnt] in items(cwd_counts)
    if cnt > max_cnt
      let max_cnt = cnt
      let found_cwd = cwd
    endif
  endfor

  return {'cwd': found_cwd, 'hits': max_cnt}
endfunction

function! s:norm_path(p) abort
  let p = fnamemodify(a:p, ':p')
  return substitute(p, '/\+$', '', '')
endfunction

" Get git root for a directory, fallback to directory itself
function! s:get_git_root(dir) abort
  " Safety: handle empty or invalid directory
  if empty(a:dir)
    return ''
  endif

  if !executable('git')
    return s:norm_path(a:dir)
  endif

  " Use deps/cmd.vim layer for external command execution
  let result = cc_history#deps#cmd#run(['git', '-C', a:dir, 'rev-parse', '--show-toplevel'])

  if result.ok && !empty(result.stdout)
    return s:norm_path(result.stdout[0])
  endif

  return s:norm_path(a:dir)
endfunction

" Test helper function to expose s:extract_cwd_from_file for integration tests
function! cc_history#index#extract_cwd_from_file_for_test(filepath, max_lines) abort
  return s:extract_cwd_from_file(a:filepath, a:max_lines)
endfunction

let &cpo = s:save_cpo
unlet s:save_cpo
