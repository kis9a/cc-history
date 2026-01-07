scriptencoding utf-8
" test/format.vim - Tests for formatting functions
" Run with: themis --reporter spec test/format.vim

let s:suite = themis#suite('cc_history#internal#format')
let s:assert = themis#helper('assert')

function! s:suite.timestamp_formats_correctly() abort
  let iso = '2026-01-02T15:30:45.123Z'
  let formatted = cc_history#internal#format#timestamp(iso)

  " Default format is now '%Y-%m-%d %H:%M' (defined in plugin/cc_history.vim)
  call s:assert.equals(formatted, '2026-01-02 15:30')
endfunction

function! s:suite.timestamp_handles_invalid_format() abort
  let invalid = 'not-a-timestamp'
  let formatted = cc_history#internal#format#timestamp(invalid)

  call s:assert.equals(formatted, invalid)
endfunction

function! s:suite.project_name_extracts_correctly() abort
  let filepath = '/Users/test/.claude/projects/-Users-test-dev/session.jsonl'
  let project = cc_history#internal#format#project_name(filepath)

  call s:assert.equals(project, 'dev')
endfunction

function! s:suite.project_name_extracts_from_full_path() abort
  let filepath = '/Users/test/.claude/projects/-Users-test--vim-plugged-cc-history/session.jsonl'
  let project = cc_history#internal#format#project_name(filepath)

  call s:assert.equals(project, 'vim-plugged-cc-history')
endfunction

function! s:suite.project_name_handles_short_path() abort
  let filepath = 'session.jsonl'
  let project = cc_history#internal#format#project_name(filepath)

  call s:assert.equals(project, 'unknown')
endfunction

function! s:suite.oneline_removes_newlines() abort
  let text = "line1\nline2\nline3"
  let oneline = cc_history#internal#format#oneline(text, 100)

  call s:assert.equals(oneline, 'line1 line2 line3')
endfunction

function! s:suite.oneline_truncates_long_text() abort
  let text = repeat('a', 100)
  let oneline = cc_history#internal#format#oneline(text, 50)

  call s:assert.equals(len(oneline), 50)
  call s:assert.match(oneline, '\.\.\.$')
endfunction

function! s:suite.oneline_preserves_short_text() abort
  let text = 'short text'
  let oneline = cc_history#internal#format#oneline(text, 50)

  call s:assert.equals(oneline, text)
endfunction

function! s:suite.oneline_handles_empty_text() abort
  let text = ''
  let oneline = cc_history#internal#format#oneline(text, 50)

  call s:assert.equals(oneline, '')
endfunction
