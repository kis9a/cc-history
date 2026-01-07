scriptencoding utf-8
" test/jsonl_robustness.vim - Robustness tests for JSONL parsing
" Tests for type validation, malformed data handling, and edge cases
" Run with: themis --reporter spec test/jsonl_robustness.vim

let s:suite = themis#suite('cc_history#internal#jsonl#robustness')
let s:assert = themis#helper('assert')

" ==============================================================================
" P0 #1: Type Checks for s:parse_line()
" ==============================================================================

function! s:suite.rejects_json_array_as_root() abort
  " json_decode() returns array instead of dict
  let line = '[{"timestamp":"2026-01-02T10:30:00.000Z","message":{"role":"user","content":"test"}}]'
  let entry = cc_history#internal#jsonl#parse_line(line, '/test.jsonl')

  call s:assert.empty(entry)
endfunction

function! s:suite.rejects_json_string_as_root() abort
  " json_decode() returns string instead of dict
  let line = '"just a string"'
  let entry = cc_history#internal#jsonl#parse_line(line, '/test.jsonl')

  call s:assert.empty(entry)
endfunction

function! s:suite.rejects_json_number_as_root() abort
  " json_decode() returns number instead of dict
  let line = '42'
  let entry = cc_history#internal#jsonl#parse_line(line, '/test.jsonl')

  call s:assert.empty(entry)
endfunction

function! s:suite.rejects_non_string_timestamp() abort
  " timestamp is a number instead of string
  let line = '{"timestamp":1234567890,"message":{"role":"user","content":"test"}}'
  let entry = cc_history#internal#jsonl#parse_line(line, '/test.jsonl')

  call s:assert.empty(entry)
endfunction

function! s:suite.rejects_timestamp_as_object() abort
  " timestamp is an object instead of string
  let line = '{"timestamp":{"value":"2026-01-02"},"message":{"role":"user","content":"test"}}'
  let entry = cc_history#internal#jsonl#parse_line(line, '/test.jsonl')

  call s:assert.empty(entry)
endfunction

function! s:suite.rejects_message_as_string() abort
  " message is a string instead of dict
  let line = '{"timestamp":"2026-01-02T10:30:00.000Z","message":"user: test"}'
  let entry = cc_history#internal#jsonl#parse_line(line, '/test.jsonl')

  call s:assert.empty(entry)
endfunction

function! s:suite.rejects_message_as_array() abort
  " message is an array instead of dict
  let line = '{"timestamp":"2026-01-02T10:30:00.000Z","message":["user","test"]}'
  let entry = cc_history#internal#jsonl#parse_line(line, '/test.jsonl')

  call s:assert.empty(entry)
endfunction

" ==============================================================================
" P0 #3: readfile() Error Handling
" ==============================================================================

function! s:suite.parse_file_handles_nonexistent_file() abort
  " Should return empty array without throwing error
  let entries = cc_history#internal#jsonl#parse_file('/nonexistent/path/to/file.jsonl', {})

  call s:assert.equals(entries, [])
endfunction

function! s:suite.parse_file_handles_permission_denied() abort
  " Create a file and make it unreadable
  let tmpfile = tempname()
  call writefile(['{"timestamp":"2026-01-02T10:30:00.000Z","message":{"role":"user","content":"test"}}'], tmpfile)

  " Make file unreadable (chmod 000)
  call system('chmod 000 ' . shellescape(tmpfile))

  try
    " Should handle permission error gracefully
    let entries = cc_history#internal#jsonl#parse_file(tmpfile, {})
    call s:assert.equals(entries, [])
  finally
    " Cleanup: restore permissions and delete
    call system('chmod 644 ' . shellescape(tmpfile))
    call delete(tmpfile)
  endtry
endfunction

" ==============================================================================
" P1 #4: Enhanced s:extract_content() for Better Coverage
" ==============================================================================

function! s:suite.extract_content_handles_dict_with_text_key() abort
  " Content is dict with 'text' key: {"text": "..."}
  let line = '{"timestamp":"2026-01-02T10:30:00.000Z","message":{"role":"user","content":{"text":"dict content"}}}'
  let entry = cc_history#internal#jsonl#parse_line(line, '/test.jsonl')

  call s:assert.not_empty(entry)
  call s:assert.equals(entry.content, 'dict content')
endfunction

function! s:suite.extract_content_rejects_dict_without_text_key() abort
  " Content is dict without 'text' key
  let line = '{"timestamp":"2026-01-02T10:30:00.000Z","message":{"role":"user","content":{"value":"wrong key"}}}'
  let entry = cc_history#internal#jsonl#parse_line(line, '/test.jsonl')

  call s:assert.empty(entry)
endfunction

function! s:suite.extract_content_handles_multi_part_array() abort
  " Content array with multiple text elements
  let line = '{"timestamp":"2026-01-02T10:30:00.000Z","message":{"role":"user","content":[{"text":"part 1"},{"text":"part 2"},{"text":"part 3"}]}}'
  let entry = cc_history#internal#jsonl#parse_line(line, '/test.jsonl')

  call s:assert.not_empty(entry)
  call s:assert.equals(entry.content, "part 1\npart 2\npart 3")
endfunction

function! s:suite.extract_content_skips_non_dict_array_items() abort
  " Array with mixed types - should skip non-dict items
  let line = '{"timestamp":"2026-01-02T10:30:00.000Z","message":{"role":"user","content":[{"text":"valid"},"string item",42,{"text":"also valid"}]}}'
  let entry = cc_history#internal#jsonl#parse_line(line, '/test.jsonl')

  call s:assert.not_empty(entry)
  call s:assert.equals(entry.content, "valid\nalso valid")
endfunction

function! s:suite.extract_content_skips_dict_without_text_in_array() abort
  " Array with dicts missing 'text' key
  let line = '{"timestamp":"2026-01-02T10:30:00.000Z","message":{"role":"user","content":[{"text":"valid"},{"type":"image"},{"text":"also valid"}]}}'
  let entry = cc_history#internal#jsonl#parse_line(line, '/test.jsonl')

  call s:assert.not_empty(entry)
  call s:assert.equals(entry.content, "valid\nalso valid")
endfunction

function! s:suite.extract_content_handles_empty_array() abort
  " Empty content array
  let line = '{"timestamp":"2026-01-02T10:30:00.000Z","message":{"role":"user","content":[]}}'
  let entry = cc_history#internal#jsonl#parse_line(line, '/test.jsonl')

  call s:assert.empty(entry)
endfunction

function! s:suite.extract_content_rejects_array_without_valid_text() abort
  " Array with no valid text elements
  let line = '{"timestamp":"2026-01-02T10:30:00.000Z","message":{"role":"user","content":[{"type":"image"},{"data":"..."}]}}'
  let entry = cc_history#internal#jsonl#parse_line(line, '/test.jsonl')

  call s:assert.empty(entry)
endfunction

function! s:suite.extract_content_handles_dict_with_non_string_text() abort
  " Dict with text key but non-string value
  let line = '{"timestamp":"2026-01-02T10:30:00.000Z","message":{"role":"user","content":{"text":42}}}'
  let entry = cc_history#internal#jsonl#parse_line(line, '/test.jsonl')

  call s:assert.empty(entry)
endfunction

function! s:suite.extract_content_handles_array_with_non_string_text() abort
  " Array with text key but non-string value
  let line = '{"timestamp":"2026-01-02T10:30:00.000Z","message":{"role":"user","content":[{"text":123},{"text":"valid"}]}}'
  let entry = cc_history#internal#jsonl#parse_line(line, '/test.jsonl')

  call s:assert.not_empty(entry)
  call s:assert.equals(entry.content, 'valid')
endfunction

" ==============================================================================
" Malformed JSONL Graceful Handling
" ==============================================================================

function! s:suite.handles_multiple_malformed_lines() abort
  " Create temp file with mix of valid and malformed lines
  let tmpfile = tempname()
  let lines = [
        \ 'not json at all',
        \ '{"timestamp":"2026-01-02T10:30:00.000Z","message":{"role":"user","content":"valid 1"}}',
        \ '{"broken":',
        \ '["array","root"]',
        \ '{"timestamp":"2026-01-02T10:30:01.000Z","message":{"role":"user","content":"valid 2"}}',
        \ '42',
        \ '',
        \ '{"timestamp":"2026-01-02T10:30:02.000Z","message":{"role":"user","content":"valid 3"}}',
        \ ]
  call writefile(lines, tmpfile)

  try
    let entries = cc_history#internal#jsonl#parse_file(tmpfile, {})

    " Should successfully parse only the 3 valid entries
    call s:assert.equals(len(entries), 3)
    call s:assert.equals(entries[0].content, 'valid 1')
    call s:assert.equals(entries[1].content, 'valid 2')
    call s:assert.equals(entries[2].content, 'valid 3')
  finally
    call delete(tmpfile)
  endtry
endfunction

function! s:suite.handles_unicode_and_special_chars() abort
  " Unicode characters and special chars in content
  let line = '{"timestamp":"2026-01-02T10:30:00.000Z","message":{"role":"user","content":"Hello 世界 🌍 \n\t\r"}}'
  let entry = cc_history#internal#jsonl#parse_line(line, '/test.jsonl')

  call s:assert.not_empty(entry)
  call s:assert.equals(entry.content, "Hello 世界 🌍 \n\t\r")
endfunction

function! s:suite.handles_very_long_content() abort
  " Very long content string (1000+ chars)
  let long_text = repeat('a', 1000)
  let line = '{"timestamp":"2026-01-02T10:30:00.000Z","message":{"role":"user","content":"' . long_text . '"}}'
  let entry = cc_history#internal#jsonl#parse_line(line, '/test.jsonl')

  call s:assert.not_empty(entry)
  call s:assert.equals(len(entry.content), 1000)
endfunction

function! s:suite.handles_nested_json_in_content() abort
  " JSON-like content that should be treated as plain text
  let line = '{"timestamp":"2026-01-02T10:30:00.000Z","message":{"role":"user","content":"Check this JSON: {\"key\": \"value\"}"}}'
  let entry = cc_history#internal#jsonl#parse_line(line, '/test.jsonl')

  call s:assert.not_empty(entry)
  call s:assert.equals(entry.content, 'Check this JSON: {"key": "value"}')
endfunction

" ==============================================================================
" Edge Cases and Boundary Conditions
" ==============================================================================

function! s:suite.handles_null_values() abort
  " Null values in optional fields
  let line = '{"timestamp":"2026-01-02T10:30:00.000Z","message":{"role":"user","content":"test"},"sessionId":null,"cwd":null}'
  let entry = cc_history#internal#jsonl#parse_line(line, '/test.jsonl')

  call s:assert.not_empty(entry)
  call s:assert.equals(entry.content, 'test')
  " Note: VimScript's json_decode() converts null to v:null
  " get() with default should handle this
endfunction

function! s:suite.handles_missing_optional_fields() abort
  " Missing sessionId and cwd (optional fields)
  let line = '{"timestamp":"2026-01-02T10:30:00.000Z","message":{"role":"user","content":"test"}}'
  let entry = cc_history#internal#jsonl#parse_line(line, '/test.jsonl')

  call s:assert.not_empty(entry)
  call s:assert.equals(entry.content, 'test')
  call s:assert.equals(entry.sessionId, '')
  call s:assert.equals(entry.cwd, '')
endfunction

function! s:suite.handles_extra_unknown_fields() abort
  " Extra fields that aren't part of the schema
  let line = '{"timestamp":"2026-01-02T10:30:00.000Z","message":{"role":"user","content":"test"},"unknown":"field","extra":123}'
  let entry = cc_history#internal#jsonl#parse_line(line, '/test.jsonl')

  call s:assert.not_empty(entry)
  call s:assert.equals(entry.content, 'test')
endfunction

function! s:suite.parse_file_with_max_lines_uses_default() abort
  " Create temp file with 5 entries
  let tmpfile = tempname()
  let lines = []
  for i in range(1, 5)
    call add(lines, '{"timestamp":"2026-01-02T10:30:0' . i . '.000Z","message":{"role":"user","content":"line ' . i . '"}}')
  endfor
  call writefile(lines, tmpfile)

  try
    " Save original global setting
    let original = get(g:, 'cc_history_max_lines_per_file', -1)

    " Set global default to 3
    let g:cc_history_max_lines_per_file = 3

    " Parse with default (should use global setting and get LAST 3 lines)
    let entries = cc_history#internal#jsonl#parse_file(tmpfile, {})
    call s:assert.equals(len(entries), 3)
    " Verify we got the LAST 3 lines (tail behavior)
    call s:assert.equals(entries[0].content, 'line 3')
    call s:assert.equals(entries[2].content, 'line 5')

    " Restore original setting
    if original == -1
      unlet! g:cc_history_max_lines_per_file
    else
      let g:cc_history_max_lines_per_file = original
    endif
  finally
    call delete(tmpfile)
  endtry
endfunction

" ==============================================================================
" Tail Reading Tests (CRITICAL FIX)
" ==============================================================================

function! s:suite.read_tail_lines_gets_last_N_lines() abort
  " Create file with 100 lines
  let tmpfile = tempname() . '.jsonl'
  let lines = []
  for i in range(1, 100)
    call add(lines, printf('{"timestamp":"2026-01-01T00:00:%02d.000Z","message":{"role":"user","content":"Line %d"}}', i, i))
  endfor
  call writefile(lines, tmpfile)

  try
    " Read last 10 lines
    let entries = cc_history#internal#jsonl#parse_file(tmpfile, {'max_lines': 10})

    " Should get lines 91-100, not lines 1-10
    call s:assert.equals(len(entries), 10)
    call s:assert.match(entries[0].content, 'Line 91')
    call s:assert.match(entries[-1].content, 'Line 100')
  finally
    call delete(tmpfile)
  endtry
endfunction

function! s:suite.read_tail_lines_unlimited_gets_all() abort
  let tmpfile = tempname() . '.jsonl'
  let lines = []
  for i in range(1, 50)
    call add(lines, printf('{"timestamp":"2026-01-01T00:00:%02d.000Z","message":{"role":"user","content":"Line %d"}}', i, i))
  endfor
  call writefile(lines, tmpfile)

  try
    " Read with max_lines=0 (unlimited)
    let entries = cc_history#internal#jsonl#parse_file(tmpfile, {'max_lines': 0})

    " Should get all 50 lines
    call s:assert.equals(len(entries), 50)
  finally
    call delete(tmpfile)
  endtry
endfunction

function! s:suite.parse_file_silent_mode_suppresses_warnings() abort
  " Test silent mode doesn't crash (can't easily test warning suppression)
  let tmpfile = tempname() . '.jsonl'
  call writefile(['{"invalid json}'], tmpfile)

  try
    let entries = cc_history#internal#jsonl#parse_file(tmpfile, {'silent': 1})
    " Should return empty without crashing
    call s:assert.true(type(entries) == type([]))
  finally
    call delete(tmpfile)
  endtry
endfunction

function! s:suite.tail_reading_handles_fewer_lines_than_max() abort
  " File has 5 lines, request 10 - should get all 5
  let tmpfile = tempname() . '.jsonl'
  let lines = []
  for i in range(1, 5)
    call add(lines, printf('{"timestamp":"2026-01-01T00:00:%02d.000Z","message":{"role":"user","content":"Line %d"}}', i, i))
  endfor
  call writefile(lines, tmpfile)

  try
    let entries = cc_history#internal#jsonl#parse_file(tmpfile, {'max_lines': 10})
    call s:assert.equals(len(entries), 5)
    call s:assert.match(entries[0].content, 'Line 1')
    call s:assert.match(entries[-1].content, 'Line 5')
  finally
    call delete(tmpfile)
  endtry
endfunction

function! s:suite.tail_reading_with_exact_match() abort
  " File has exactly max_lines entries
  let tmpfile = tempname() . '.jsonl'
  let lines = []
  for i in range(1, 20)
    call add(lines, printf('{"timestamp":"2026-01-01T00:00:%02d.000Z","message":{"role":"user","content":"Line %d"}}', i, i))
  endfor
  call writefile(lines, tmpfile)

  try
    let entries = cc_history#internal#jsonl#parse_file(tmpfile, {'max_lines': 20})
    call s:assert.equals(len(entries), 20)
    call s:assert.match(entries[0].content, 'Line 1')
    call s:assert.match(entries[-1].content, 'Line 20')
  finally
    call delete(tmpfile)
  endtry
endfunction
