scriptencoding utf-8
" test/fs.vim - Tests for fs (filesystem) operations
" Run with: themis --reporter spec test/fs.vim

let s:suite = themis#suite('cc_history#deps#fs')
let s:assert = themis#helper('assert')

function! s:suite.before_each() abort
  " Save original projects root
  let s:original_root = get(g:, 'cc_history_projects_root', '')
endfunction

function! s:suite.after_each() abort
  " Restore original projects root
  if !empty(s:original_root)
    let g:cc_history_projects_root = s:original_root
  else
    unlet! g:cc_history_projects_root
  endif
endfunction

" Test that list_projects() handles regex special characters safely
function! s:suite.list_projects_handles_regex_chars() abort
  " Create temporary directory structure for testing
  let temp_root = '/tmp/cc_history_test_' . localtime()
  call mkdir(temp_root, 'p')

  try
    " Create test project directories with regex special characters
    let test_dirs = [
          \ '-test-project',
          \ '-test.project',
          \ '-test[1]',
          \ '-another-project'
          \ ]

    for dir in test_dirs
      call mkdir(temp_root . '/' . dir, 'p')
    endfor

    let g:cc_history_projects_root = temp_root

    " Test 1: Search for project with dots (should not be treated as regex wildcard)
    let opts1 = {'project': 'test.project'}
    let result1 = cc_history#deps#fs#list_projects(opts1)
    call s:assert.equals(len(result1), 1)
    call s:assert.equals(fnamemodify(result1[0], ':t'), '-test.project')

    " Test 2: Search for project with brackets (should not be treated as regex character class)
    let opts2 = {'project': 'test[1]'}
    let result2 = cc_history#deps#fs#list_projects(opts2)
    call s:assert.equals(len(result2), 1)
    call s:assert.equals(fnamemodify(result2[0], ':t'), '-test[1]')

    " Test 3: Partial match should still work with \V
    let opts3 = {'project': 'test'}
    let result3 = cc_history#deps#fs#list_projects(opts3)
    " Should match: -test-project, -test.project, -test[1]
    call s:assert.equals(len(result3), 3)

  finally
    " Cleanup temporary directories
    if isdirectory(temp_root)
      call system('rm -rf ' . shellescape(temp_root))
    endif
  endtry
endfunction

" Test that list_projects() returns empty list when root doesn't exist
function! s:suite.list_projects_returns_empty_when_root_missing() abort
  let g:cc_history_projects_root = '/nonexistent/path/to/projects'
  let opts = {}
  let result = cc_history#deps#fs#list_projects(opts)

  call s:assert.empty(result)
endfunction

" Test that list_projects() filters by project name correctly
function! s:suite.list_projects_filters_by_name() abort
  " Create temporary directory structure
  let temp_root = '/tmp/cc_history_filter_' . localtime()
  call mkdir(temp_root, 'p')

  try
    let test_dirs = ['-project-a', '-project-b', '-other']
    for dir in test_dirs
      call mkdir(temp_root . '/' . dir, 'p')
    endfor

    let g:cc_history_projects_root = temp_root

    " Filter by 'project'
    let opts = {'project': 'project'}
    let result = cc_history#deps#fs#list_projects(opts)

    call s:assert.equals(len(result), 2)
    let names = map(copy(result), 'fnamemodify(v:val, ":t")')
    call s:assert.true(index(names, '-project-a') >= 0)
    call s:assert.true(index(names, '-project-b') >= 0)

  finally
    if isdirectory(temp_root)
      call system('rm -rf ' . shellescape(temp_root))
    endif
  endtry
endfunction

" Test that list_sessions_sorted() returns sessions sorted by mtime (newest first)
function! s:suite.list_sessions_sorted_by_mtime() abort
  " Create temporary directory structure
  let temp_root = '/tmp/cc_history_sorted_' . localtime()
  call mkdir(temp_root, 'p')

  try
    " Create test session files with different mtimes
    let old_file = temp_root . '/20240101-120000-old.jsonl'
    let mid_file = temp_root . '/20240201-120000-mid.jsonl'
    let new_file = temp_root . '/20240301-120000-new.jsonl'

    " Create files in non-chronological order
    call writefile(['{}'], mid_file)
    sleep 1
    call writefile(['{}'], old_file)
    sleep 1
    call writefile(['{}'], new_file)

    " Touch files to set specific mtimes (newest first)
    " Note: We rely on creation order above to set different mtimes

    let result = cc_history#deps#fs#list_sessions_sorted(temp_root)

    " Verify we got 3 files
    call s:assert.equals(len(result), 3)

    " Verify they are sorted by mtime (newest first)
    " The newest file should be first
    call s:assert.match(result[0], 'new.jsonl$')

    " Verify middle file is in the middle
    call s:assert.match(result[1], 'old.jsonl$')

    " Verify oldest file is last
    call s:assert.match(result[2], 'mid.jsonl$')

  finally
    if isdirectory(temp_root)
      call system('rm -rf ' . shellescape(temp_root))
    endif
  endtry
endfunction

" Test that list_sessions_sorted() returns empty list for non-existent directory
function! s:suite.list_sessions_sorted_returns_empty_for_nonexistent() abort
  let result = cc_history#deps#fs#list_sessions_sorted('/nonexistent/directory')
  call s:assert.empty(result)
endfunction

" Test that list_sessions_sorted() handles empty directory
function! s:suite.list_sessions_sorted_handles_empty_directory() abort
  let temp_root = '/tmp/cc_history_empty_' . localtime()
  call mkdir(temp_root, 'p')

  try
    let result = cc_history#deps#fs#list_sessions_sorted(temp_root)
    call s:assert.empty(result)
  finally
    if isdirectory(temp_root)
      call system('rm -rf ' . shellescape(temp_root))
    endif
  endtry
endfunction
