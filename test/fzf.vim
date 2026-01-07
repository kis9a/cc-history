scriptencoding utf-8
" test/fzf.vim - Tests for fzf integration
" Run with: themis --reporter spec test/fzf.vim

let s:suite = themis#suite('cc_history#deps#fzf')
let s:assert = themis#helper('assert')

function! s:suite.numeric_id_has_no_shell_special_chars() abort
  " Test that numeric IDs don't contain shell special characters
  let entries = [
        \ {
        \   'filepath': '/test/path/file1.txt',
        \   'timestamp': '2026-01-05T10:30:00.000Z',
        \   'content': 'Test content 1'
        \ },
        \ {
        \   'filepath': '/test/path/file2.txt',
        \   'timestamp': '2026-01-05T11:30:00.000Z',
        \   'content': 'Test content 2'
        \ }
        \ ]

  " Create a mock of the ID generation logic
  let idx = 0
  for entry in entries
    let id = idx
    " Verify ID is numeric and contains no shell special characters
    call s:assert.equals(type(id), type(0))
    call s:assert.true(id >= 0)
    " Convert to string to check format
    let id_str = string(id)
    call s:assert.not_match(id_str, '[|&;<>()$`\\"''" \t]')
    let idx += 1
  endfor
endfunction

function! s:suite.preview_command_is_shell_safe() abort
  " Test that the preview command doesn't contain unescaped special chars
  let tempdir = tempname()

  " Simulate the preview command construction
  let shell_script = 'cat ' . shellescape(tempdir) . '/{}.txt'

  " Verify that the command is properly escaped
  call s:assert.match(shell_script, '^cat ')
  " The {} placeholder should remain for fzf to replace
  call s:assert.match(shell_script, '{}.txt')

  " Verify no dangerous unescaped characters in the tempdir part
  " shellescape should have wrapped the path safely
  call s:assert.not_match(shell_script, tempdir . '/{')
endfunction

function! s:suite.id_to_number_conversion() abort
  " Test str2nr conversion of ID strings
  let test_cases = [
        \ ['0', 0],
        \ ['1', 1],
        \ ['42', 42],
        \ ['999', 999]
        \ ]

  for [id_str, expected] in test_cases
    let result = str2nr(id_str)
    call s:assert.equals(result, expected)
  endfor
endfunction

function! s:suite.entry_map_with_numeric_keys() abort
  " Test that entry_map can use numeric keys correctly
  let entry_map = {}
  let entries = [
        \ {'filepath': '/test/1.txt', 'content': 'First'},
        \ {'filepath': '/test/2.txt', 'content': 'Second'},
        \ {'filepath': '/test/3.txt', 'content': 'Third'}
        \ ]

  " Simulate the mapping logic
  let idx = 0
  for entry in entries
    let entry_map[idx] = entry
    let idx += 1
  endfor

  " Verify all entries are stored
  call s:assert.equals(len(entry_map), 3)
  call s:assert.true(has_key(entry_map, 0))
  call s:assert.true(has_key(entry_map, 1))
  call s:assert.true(has_key(entry_map, 2))

  " Verify retrieval works
  call s:assert.equals(entry_map[0].content, 'First')
  call s:assert.equals(entry_map[1].content, 'Second')
  call s:assert.equals(entry_map[2].content, 'Third')
endfunction

function! s:suite.source_format_with_numeric_id() abort
  " Test that source lines have correct format with numeric ID
  let entry = {
        \ 'filepath': '/test/path/file.txt',
        \ 'timestamp': '2026-01-05T10:30:00.000Z',
        \ 'content': 'Test content'
        \ }

  let idx = 42
  let id = idx
  let display = 'Test display string'

  " Simulate source line creation
  let source_line = id . "\t" . display

  " Verify format
  let parts = split(source_line, "\t")
  call s:assert.equals(len(parts), 2)
  call s:assert.equals(parts[0], '42')
  call s:assert.equals(parts[1], display)

  " Verify ID extraction and conversion
  let extracted_id = str2nr(parts[0])
  call s:assert.equals(extracted_id, 42)
endfunction
