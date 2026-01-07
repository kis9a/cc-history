scriptencoding utf-8
" test/insert.vim - Tests for insert functions
" Run with: themis --reporter spec test/insert.vim

let s:suite = themis#suite('cc_history#internal#insert')
let s:assert = themis#helper('assert')

function! s:suite.before_each() abort
  " Create a scratch buffer for testing
  enew
  setlocal modifiable
  setlocal buftype=nofile
  setlocal bufhidden=wipe
endfunction

function! s:suite.after_each() abort
  " Clean up buffer
  if bufexists(bufnr('%'))
    bwipeout!
  endif
endfunction

" Test single-line insertion at column 1
function! s:suite.insert_single_line_at_col_1() abort
  call setline(1, 'existing')
  call cursor(1, 1)

  let result = cc_history#internal#insert#at_cursor('inserted')

  call s:assert.true(result)
  call s:assert.equals(getline(1), 'insertedexisting')
  call s:assert.equals(col('.'), 9) " After 'inserted'
endfunction

" Test multi-line insertion at column 1
function! s:suite.insert_multi_line_at_col_1() abort
  call setline(1, 'existing')
  call cursor(1, 1)

  let result = cc_history#internal#insert#at_cursor("line1\nline2")

  call s:assert.true(result)
  call s:assert.equals(getline(1), 'line1')
  call s:assert.equals(getline(2), 'line2existing')
  call s:assert.equals(line('.'), 2)
  call s:assert.equals(col('.'), 6) " After 'line2'
endfunction

" Test single-line insertion at column > 1 (regression check)
function! s:suite.insert_single_line_at_col_middle() abort
  call setline(1, 'before after')
  call cursor(1, 8) " Between 'before' and 'after'

  let result = cc_history#internal#insert#at_cursor('inserted')

  call s:assert.true(result)
  call s:assert.equals(getline(1), 'before insertedafter')
  call s:assert.equals(col('.'), 16) " After 'inserted'
endfunction

" Test multi-line insertion at column > 1 (regression check)
function! s:suite.insert_multi_line_at_col_middle() abort
  call setline(1, 'before after')
  call cursor(1, 8) " Between 'before' and 'after'

  let result = cc_history#internal#insert#at_cursor("line1\nline2")

  call s:assert.true(result)
  call s:assert.equals(getline(1), 'before line1')
  call s:assert.equals(getline(2), 'line2after')
  call s:assert.equals(line('.'), 2)
  call s:assert.equals(col('.'), 6) " After 'line2'
endfunction

" Test insertion at end of line (on last character)
function! s:suite.insert_at_end_of_line() abort
  call setline(1, 'text')
  " Cursor on the last character (Vim clamps col 5 to col 4 for 4-char line)
  call cursor(1, 4)

  let result = cc_history#internal#insert#at_cursor(' appended')

  call s:assert.true(result)
  " Inserts between 'tex' and 't' (at column 4)
  call s:assert.equals(getline(1), 'tex appendedt')
  call s:assert.equals(col('.'), 13)
endfunction

" Test insertion in empty buffer
function! s:suite.insert_in_empty_buffer() abort
  call cursor(1, 1)

  let result = cc_history#internal#insert#at_cursor('new content')

  call s:assert.true(result)
  call s:assert.equals(getline(1), 'new content')
  call s:assert.equals(col('.'), 11)
endfunction

" Test insertion with empty content
function! s:suite.insert_empty_content() abort
  call setline(1, 'existing')
  call cursor(1, 1)

  let result = cc_history#internal#insert#at_cursor('')

  call s:assert.true(result)
  call s:assert.equals(getline(1), 'existing')
  call s:assert.equals(col('.'), 1)
endfunction

" Test insertion in non-modifiable buffer
function! s:suite.insert_in_non_modifiable_buffer() abort
  call setline(1, 'existing')
  setlocal nomodifiable
  call cursor(1, 1)

  let result = cc_history#internal#insert#at_cursor('text')

  call s:assert.false(result)
  call s:assert.equals(getline(1), 'existing')
endfunction

" Test multi-line insertion with trailing newline
function! s:suite.insert_multi_line_with_trailing_newline() abort
  call setline(1, 'existing')
  call cursor(1, 1)

  let result = cc_history#internal#insert#at_cursor("line1\nline2\n")

  call s:assert.true(result)
  call s:assert.equals(getline(1), 'line1')
  call s:assert.equals(getline(2), 'line2')
  call s:assert.equals(getline(3), 'existing')
  call s:assert.equals(line('.'), 3)
endfunction
