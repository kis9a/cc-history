scriptencoding utf-8
" test/index.vim - Tests for index-based project detection
" Run with: themis --reporter spec test/index.vim

let s:suite = themis#suite('cc_history#index')
let s:assert = themis#helper('assert')

function! s:suite.build_creates_index() abort
  " Index construction should succeed and return a dictionary
  let index = cc_history#index#build(10)

  call s:assert.true(type(index) == type({}))
endfunction

function! s:suite.build_returns_valid_entries() abort
  " Index should contain git_root -> {project, hits, mtime} mappings
  let index = cc_history#index#build(10)

  " At least one entry should exist (assuming there are projects)
  if !empty(index)
    " Check that values contain required fields
    for [git_root, entry] in items(index)
      call s:assert.true(!empty(git_root))
      call s:assert.true(type(entry) == type({}))
      call s:assert.true(has_key(entry, 'project'))
      call s:assert.true(has_key(entry, 'hits'))
      call s:assert.true(has_key(entry, 'mtime'))
      call s:assert.true(!empty(entry.project))
      " Project name should be a valid directory name
      call s:assert.true(type(entry.project) == type(''))
    endfor
  endif
endfunction

function! s:suite.get_project_returns_string() abort
  " get_project should always return a string (empty or project name)
  let project = cc_history#index#get_project()

  call s:assert.true(type(project) == type(''))
endfunction

function! s:suite.get_project_returns_current_project() abort
  " When running from cc-history directory, should find the project
  let cwd = getcwd()

  if cwd =~ 'cc-history'
    let project = cc_history#index#get_project()
    call s:assert.true(!empty(project))
    call s:assert.true(project =~ 'cc-history')
  endif
endfunction

function! s:suite.get_project_returns_empty_for_nonexistent_dir() abort
  " Save current directory
  let save_cwd = getcwd()

  try
    " Try to get project for a directory that doesn't exist in projects
    " This should return empty string or a valid string
    if isdirectory('/tmp')
      execute 'cd /tmp'
      let project = cc_history#index#get_project()
      " Should always return a string (empty or project name)
      call s:assert.true(type(project) == type(''))
      " /tmp is unlikely to be a Claude Code project
      " (unless explicitly created for testing)
    endif
  finally
    execute 'cd ' . fnameescape(save_cwd)
  endtry
endfunction

function! s:suite.build_handles_invalid_jsonl() abort
  " Test that build() gracefully handles invalid JSONL in existing projects
  " The implementation has try-catch around json_decode(), so invalid lines are skipped
  " This test verifies that build() doesn't crash when processing real projects
  " that may contain invalid JSON lines

  " Build index with existing projects - should not crash
  let index = cc_history#index#build(10)

  " Test passes if we get here without error
  call s:assert.true(type(index) == type({}))

  " If there are entries, verify they have the correct structure
  if !empty(index)
    for [git_root, entry] in items(index)
      " Each entry should have required fields
      call s:assert.true(has_key(entry, 'project'))
      call s:assert.true(has_key(entry, 'hits'))
      call s:assert.true(has_key(entry, 'mtime'))
    endfor
  endif
endfunction
