scriptencoding utf-8
" test/jsonl.vim - Tests for JSONL parsing
" Run with: themis --reporter spec test/jsonl.vim

let s:suite = themis#suite('cc_history#internal#jsonl')
let s:assert = themis#helper('assert')

function! s:suite.before_each() abort
  " Setup test data
  let s:valid_user_msg = '{"timestamp":"2026-01-02T10:30:00.000Z","type":"user","message":{"role":"user","content":"test prompt"},"sessionId":"abc123"}'
  let s:valid_assistant_msg = '{"timestamp":"2026-01-02T10:30:01.000Z","type":"assistant","message":{"role":"assistant","content":"test response"}}'
  let s:broken_json = '{"timestamp":"2026-01-02T10:30:00.000Z","type":"user"'
  let s:missing_timestamp = '{"type":"user","message":{"role":"user","content":"test"}}'
  let s:missing_message = '{"timestamp":"2026-01-02T10:30:00.000Z","type":"user"}'
  let s:empty_line = ''
endfunction

function! s:suite.parse_valid_user_message() abort
  let entry = cc_history#internal#jsonl#parse_line(s:valid_user_msg, '/test.jsonl')

  call s:assert.not_empty(entry)
  call s:assert.equals(entry.timestamp, '2026-01-02T10:30:00.000Z')
  call s:assert.equals(entry.content, 'test prompt')
  call s:assert.equals(entry.sessionId, 'abc123')
  call s:assert.equals(entry.filepath, '/test.jsonl')
endfunction

function! s:suite.ignores_assistant_messages() abort
  let entry = cc_history#internal#jsonl#parse_line(s:valid_assistant_msg, '/test.jsonl')

  call s:assert.empty(entry)
endfunction

function! s:suite.handles_broken_json() abort
  let entry = cc_history#internal#jsonl#parse_line(s:broken_json, '/test.jsonl')

  call s:assert.empty(entry)
endfunction

function! s:suite.handles_missing_timestamp() abort
  let entry = cc_history#internal#jsonl#parse_line(s:missing_timestamp, '/test.jsonl')

  call s:assert.empty(entry)
endfunction

function! s:suite.handles_missing_message() abort
  let entry = cc_history#internal#jsonl#parse_line(s:missing_message, '/test.jsonl')

  call s:assert.empty(entry)
endfunction

function! s:suite.handles_empty_line() abort
  let entry = cc_history#internal#jsonl#parse_line(s:empty_line, '/test.jsonl')

  call s:assert.empty(entry)
endfunction

function! s:suite.extracts_content_from_string() abort
  let line = '{"timestamp":"2026-01-02T10:30:00.000Z","type":"user","message":{"role":"user","content":"simple text"}}'
  let entry = cc_history#internal#jsonl#parse_line(line, '/test.jsonl')

  call s:assert.equals(entry.content, 'simple text')
endfunction

function! s:suite.extracts_content_from_array() abort
  let line = '{"timestamp":"2026-01-02T10:30:00.000Z","type":"user","message":{"role":"user","content":[{"type":"text","text":"array text"}]}}'
  let entry = cc_history#internal#jsonl#parse_line(line, '/test.jsonl')

  call s:assert.equals(entry.content, 'array text')
endfunction

function! s:suite.filters_warmup() abort
  let line = '{"timestamp":"2026-01-02T10:30:00.000Z","type":"user","message":{"role":"user","content":"Warmup"}}'
  let entry = cc_history#internal#jsonl#parse_line(line, '/test.jsonl')

  call s:assert.empty(entry)
endfunction

function! s:suite.filters_request_interrupted() abort
  let line = '{"timestamp":"2026-01-02T10:30:00.000Z","type":"user","message":{"role":"user","content":"[Request interrupted by user]"}}'
  let entry = cc_history#internal#jsonl#parse_line(line, '/test.jsonl')

  call s:assert.empty(entry)
endfunction

function! s:suite.filters_noise_with_whitespace() abort
  let line = '{"timestamp":"2026-01-02T10:30:00.000Z","type":"user","message":{"role":"user","content":"  Warmup  "}}'
  let entry = cc_history#internal#jsonl#parse_line(line, '/test.jsonl')

  call s:assert.empty(entry)
endfunction

function! s:suite.does_not_filter_warmup_in_sentence() abort
  let line = '{"timestamp":"2026-01-02T10:30:00.000Z","type":"user","message":{"role":"user","content":"Let me warmup the system"}}'
  let entry = cc_history#internal#jsonl#parse_line(line, '/test.jsonl')

  call s:assert.not_empty(entry)
  call s:assert.equals(entry.content, 'Let me warmup the system')
endfunction

function! s:suite.does_not_filter_partial_match() abort
  let line = '{"timestamp":"2026-01-02T10:30:00.000Z","type":"user","message":{"role":"user","content":"Request was interrupted"}}'
  let entry = cc_history#internal#jsonl#parse_line(line, '/test.jsonl')

  call s:assert.not_empty(entry)
  call s:assert.equals(entry.content, 'Request was interrupted')
endfunction

function! s:suite.filters_warming_up() abort
  let line = '{"timestamp":"2026-01-02T10:30:00.000Z","type":"user","message":{"role":"user","content":"Warming up"}}'
  let entry = cc_history#internal#jsonl#parse_line(line, '/test.jsonl')

  call s:assert.empty(entry)
endfunction

function! s:suite.filters_warm_up_hyphenated() abort
  let line = '{"timestamp":"2026-01-02T10:30:00.000Z","type":"user","message":{"role":"user","content":"Warm-up"}}'
  let entry = cc_history#internal#jsonl#parse_line(line, '/test.jsonl')

  call s:assert.empty(entry)
endfunction

function! s:suite.filters_request_cancelled() abort
  let line = '{"timestamp":"2026-01-02T10:30:00.000Z","type":"user","message":{"role":"user","content":"[Request cancelled]"}}'
  let entry = cc_history#internal#jsonl#parse_line(line, '/test.jsonl')

  call s:assert.empty(entry)
endfunction

function! s:suite.filters_request_canceled() abort
  let line = '{"timestamp":"2026-01-02T10:30:00.000Z","type":"user","message":{"role":"user","content":"[Request canceled]"}}'
  let entry = cc_history#internal#jsonl#parse_line(line, '/test.jsonl')

  call s:assert.empty(entry)
endfunction

function! s:suite.filters_cancelled_by_user() abort
  let line = '{"timestamp":"2026-01-02T10:30:00.000Z","type":"user","message":{"role":"user","content":"[Cancelled by user]"}}'
  let entry = cc_history#internal#jsonl#parse_line(line, '/test.jsonl')

  call s:assert.empty(entry)
endfunction

function! s:suite.filters_request_interrupted_tool_use() abort
  let line = '{"timestamp":"2026-01-02T10:30:00.000Z","type":"user","message":{"role":"user","content":"[Request interrupted by user for tool use]"}}'
  let entry = cc_history#internal#jsonl#parse_line(line, '/test.jsonl')

  call s:assert.empty(entry)
endfunction

function! s:suite.uses_custom_noise_patterns_when_set() abort
  " Save original setting
  let original = get(g:, 'cc_history_noise_patterns', [])

  " Set custom noise patterns (only filter "CustomNoise")
  let g:cc_history_noise_patterns = ['CustomNoise']

  try
    " Should filter custom noise
    let line1 = '{"timestamp":"2026-01-02T10:30:00.000Z","type":"user","message":{"role":"user","content":"CustomNoise"}}'
    let entry1 = cc_history#internal#jsonl#parse_line(line1, '/test.jsonl')
    call s:assert.empty(entry1)

    " Should NOT filter default noise (Warmup) when using custom patterns
    let line2 = '{"timestamp":"2026-01-02T10:30:00.000Z","type":"user","message":{"role":"user","content":"Warmup"}}'
    let entry2 = cc_history#internal#jsonl#parse_line(line2, '/test.jsonl')
    call s:assert.not_empty(entry2)
    call s:assert.equals(entry2.content, 'Warmup')
  finally
    " Restore original setting
    if empty(original)
      unlet! g:cc_history_noise_patterns
    else
      let g:cc_history_noise_patterns = original
    endif
  endtry
endfunction

function! s:suite.uses_default_noise_patterns_when_not_set() abort
  " Ensure g:cc_history_noise_patterns is not set
  unlet! g:cc_history_noise_patterns

  " Should filter default noise (Warmup)
  let line = '{"timestamp":"2026-01-02T10:30:00.000Z","type":"user","message":{"role":"user","content":"Warmup"}}'
  let entry = cc_history#internal#jsonl#parse_line(line, '/test.jsonl')

  call s:assert.empty(entry)
endfunction

function! s:suite.parse_file_reads_entire_file_without_max_lines() abort
  " Create a temporary test file with 5 entries
  let tmpfile = tempname()
  let lines = [
        \ '{"timestamp":"2026-01-02T10:30:00.000Z","type":"user","message":{"role":"user","content":"line 1"}}',
        \ '{"timestamp":"2026-01-02T10:30:01.000Z","type":"user","message":{"role":"user","content":"line 2"}}',
        \ '{"timestamp":"2026-01-02T10:30:02.000Z","type":"user","message":{"role":"user","content":"line 3"}}',
        \ '{"timestamp":"2026-01-02T10:30:03.000Z","type":"user","message":{"role":"user","content":"line 4"}}',
        \ '{"timestamp":"2026-01-02T10:30:04.000Z","type":"user","message":{"role":"user","content":"line 5"}}',
        \ ]
  call writefile(lines, tmpfile)

  try
    " Parse without max_lines option - should read all 5 entries
    let entries = cc_history#internal#jsonl#parse_file(tmpfile, {})
    call s:assert.equals(len(entries), 5)
    call s:assert.equals(entries[0].content, 'line 1')
    call s:assert.equals(entries[4].content, 'line 5')
  finally
    call delete(tmpfile)
  endtry
endfunction

function! s:suite.parse_file_respects_max_lines_option() abort
  " Create a temporary test file with 5 entries
  let tmpfile = tempname()
  let lines = [
        \ '{"timestamp":"2026-01-02T10:30:00.000Z","type":"user","message":{"role":"user","content":"line 1"}}',
        \ '{"timestamp":"2026-01-02T10:30:01.000Z","type":"user","message":{"role":"user","content":"line 2"}}',
        \ '{"timestamp":"2026-01-02T10:30:02.000Z","type":"user","message":{"role":"user","content":"line 3"}}',
        \ '{"timestamp":"2026-01-02T10:30:03.000Z","type":"user","message":{"role":"user","content":"line 4"}}',
        \ '{"timestamp":"2026-01-02T10:30:04.000Z","type":"user","message":{"role":"user","content":"line 5"}}',
        \ ]
  call writefile(lines, tmpfile)

  try
    " Parse with max_lines: 3 - should read LAST 3 entries (tail behavior)
    let entries = cc_history#internal#jsonl#parse_file(tmpfile, {'max_lines': 3})
    call s:assert.equals(len(entries), 3)
    call s:assert.equals(entries[0].content, 'line 3')
    call s:assert.equals(entries[2].content, 'line 5')
  finally
    call delete(tmpfile)
  endtry
endfunction

function! s:suite.parse_file_ignores_zero_or_negative_max_lines() abort
  " Create a temporary test file with 3 entries
  let tmpfile = tempname()
  let lines = [
        \ '{"timestamp":"2026-01-02T10:30:00.000Z","type":"user","message":{"role":"user","content":"line 1"}}',
        \ '{"timestamp":"2026-01-02T10:30:01.000Z","type":"user","message":{"role":"user","content":"line 2"}}',
        \ '{"timestamp":"2026-01-02T10:30:02.000Z","type":"user","message":{"role":"user","content":"line 3"}}',
        \ ]
  call writefile(lines, tmpfile)

  try
    " Parse with max_lines: 0 - should read all entries (ignore the option)
    let entries = cc_history#internal#jsonl#parse_file(tmpfile, {'max_lines': 0})
    call s:assert.equals(len(entries), 3)

    " Parse with max_lines: -1 - should read all entries (ignore the option)
    let entries = cc_history#internal#jsonl#parse_file(tmpfile, {'max_lines': -1})
    call s:assert.equals(len(entries), 3)
  finally
    call delete(tmpfile)
  endtry
endfunction
