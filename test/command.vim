scriptencoding utf-8
" test/command.vim - Tests for command argument parsing
" Run with: themis --reporter spec test/command.vim

let s:suite = themis#suite('cc_history#command')
let s:assert = themis#helper('assert')

function! s:suite.parses_no_args() abort
  let opts = s:parse_args('')

  call s:assert.empty(opts)
endfunction

function! s:suite.parses_keyword() abort
  let opts = s:parse_args('vim plugin')

  call s:assert.equals(opts.keyword, 'vim plugin')
endfunction

function! s:suite.parses_project_flag() abort
  let opts = s:parse_args('--project myproject')

  call s:assert.equals(opts.project, 'myproject')
  call s:assert.equals(opts.project_explicit, 1)
endfunction

function! s:suite.parses_project_flag_explicit_name() abort
  let opts = s:parse_args('--project test-project')

  call s:assert.equals(opts.project, 'test-project')
  call s:assert.equals(opts.project_explicit, 1)
endfunction

function! s:suite.parses_limit_flag() abort
  let opts = s:parse_args('--limit 10')

  call s:assert.equals(opts.limit, 10)
endfunction

function! s:suite.parses_limit_with_large_number() abort
  let opts = s:parse_args('--limit 100')

  call s:assert.equals(opts.limit, 100)
endfunction

function! s:suite.parses_qf_flag() abort
  let opts = s:parse_args('-qf')

  call s:assert.equals(opts.use_quickfix, 1)
endfunction

function! s:suite.parses_all_flag() abort
  let opts = s:parse_args('--all')

  call s:assert.equals(opts.all_projects, 1)
endfunction

function! s:suite.parses_combined_flags() abort
  let opts = s:parse_args('--limit 20 --project test keyword')

  call s:assert.equals(opts.limit, 20)
  call s:assert.equals(opts.project, 'test')
  call s:assert.equals(opts.keyword, 'keyword')
endfunction

function! s:suite.parses_project_with_next_option() abort
  let opts = s:parse_args('--project --limit 10')

  call s:assert.false(has_key(opts, 'project_explicit'))
  call s:assert.equals(opts.limit, 10)
endfunction

function! s:suite.parses_project_alone_at_end() abort
  let opts = s:parse_args('--project')

  call s:assert.false(has_key(opts, 'project_explicit'))
endfunction

function! s:suite.handles_multiple_keywords() abort
  let opts = s:parse_args('multiple keyword search')

  call s:assert.equals(opts.keyword, 'multiple keyword search')
endfunction

" Test quoted argument parsing
function! s:suite.parses_double_quoted_arguments() abort
  let opts = s:parse_args('"foo bar" baz')

  call s:assert.equals(opts.keyword, 'foo bar baz')
endfunction

function! s:suite.parses_project_with_quoted_value() abort
  let opts = s:parse_args('--project "my project"')

  call s:assert.equals(opts.project, 'my project')
  call s:assert.equals(opts.project_explicit, 1)
endfunction

function! s:suite.parses_single_quoted_arguments() abort
  let opts = s:parse_args("'foo bar' baz")

  call s:assert.equals(opts.keyword, 'foo bar baz')
endfunction

function! s:suite.parses_standalone_backslash_and_quotes() abort
  " Backslashes outside quotes are preserved (for Windows paths)
  " A backslash followed by a quote outside quotes starts a quoted section
  " To include literal quotes in output, use quotes inside a quoted section
  let opts = s:parse_args('"foo \"bar\" baz"')

  " Inside double quotes: foo, \, ", bar, \, ", space, baz
  " The \" sequences become literal "
  call s:assert.equals(opts.keyword, 'foo "bar" baz')
endfunction

function! s:suite.parses_mixed_quoted_and_unquoted() abort
  let opts = s:parse_args('--project "test project" keyword "search term" word')

  call s:assert.equals(opts.project, 'test project')
  call s:assert.equals(opts.keyword, 'keyword search term word')
endfunction

function! s:suite.parses_quoted_with_limit() abort
  let opts = s:parse_args('"foo bar" --limit 50')

  call s:assert.equals(opts.keyword, 'foo bar')
  call s:assert.equals(opts.limit, 50)
endfunction

function! s:suite.parses_empty_quotes() abort
  let opts = s:parse_args('"" word')

  call s:assert.equals(opts.keyword, 'word')
endfunction

function! s:suite.parses_consecutive_spaces() abort
  " Multiple spaces should be treated as one delimiter outside quotes
  let opts = s:parse_args('foo    bar')

  call s:assert.equals(opts.keyword, 'foo bar')
endfunction

function! s:suite.parses_tabs_as_delimiters() abort
  let opts = s:parse_args("foo\tbar")

  call s:assert.equals(opts.keyword, 'foo bar')
endfunction

" Test --project flag without value behavior
function! s:suite.parses_project_flag_without_value_at_end() abort
  let opts = s:parse_args('--project')

  call s:assert.false(has_key(opts, 'project_explicit'))
endfunction

function! s:suite.parses_project_flag_without_value_before_another_flag() abort
  let opts = s:parse_args('--project --limit 10')

  call s:assert.false(has_key(opts, 'project_explicit'))
  call s:assert.equals(opts.limit, 10)
endfunction

function! s:suite.parses_project_flag_without_value_before_keyword() abort
  " When --project is followed by a keyword (not starting with --)
  " The keyword should be treated as the project name
  let opts = s:parse_args('--project myproject keyword')

  call s:assert.equals(opts.project, 'myproject')
  call s:assert.equals(opts.project_explicit, 1)
  call s:assert.equals(opts.keyword, 'keyword')
endfunction

function! s:suite.distinguishes_project_name_from_flag() abort
  " Ensure that arguments starting with -- are NOT treated as project names
  let opts = s:parse_args('--project -qf')

  " project_explicit should NOT be set (-qf is not a project name)
  call s:assert.false(has_key(opts, 'project_explicit'))
  call s:assert.equals(opts.use_quickfix, 1)
endfunction

" Regression tests for backslash handling (Windows paths)
function! s:suite.preserves_backslashes_in_windows_paths() abort
  " Backslashes outside quotes should be preserved (for Windows paths)
  let opts = s:parse_args('--project C:\Users\me\project')

  call s:assert.equals(opts.project, 'C:\Users\me\project')
  call s:assert.equals(opts.project_explicit, 1)
endfunction

function! s:suite.preserves_multiple_backslashes_in_path() abort
  " Multiple backslashes in path should all be preserved
  let opts = s:parse_args('--project C:\a\b\c')

  call s:assert.equals(opts.project, 'C:\a\b\c')
  call s:assert.equals(opts.project_explicit, 1)
endfunction

function! s:suite.handles_backslash_escape_inside_double_quotes() abort
  " Backslash should act as escape inside double quotes
  let opts = s:parse_args('--project "C:\\Users\\me"')

  call s:assert.equals(opts.project, 'C:\Users\me')
  call s:assert.equals(opts.project_explicit, 1)
endfunction

function! s:suite.handles_backslash_literal_inside_single_quotes() abort
  " Single quotes preserve backslashes literally (like shell)
  " VimScript double-quoted string "..." converts \\ to \, so parser sees 'C:\Users\me'
  let opts = s:parse_args("--project 'C:\\Users\\me'")

  call s:assert.equals(opts.project, 'C:\Users\me')
  call s:assert.equals(opts.project_explicit, 1)
endfunction

function! s:suite.preserves_backslash_before_regular_chars() abort
  " Backslash before regular characters outside quotes should be preserved
  let opts = s:parse_args('keyword\test')

  call s:assert.equals(opts.keyword, 'keyword\test')
endfunction

function! s:suite.handles_escaped_quotes_with_backslash() abort
  " Backslash should escape quotes inside quoted strings
  let opts = s:parse_args('"foo \"bar\" baz"')

  call s:assert.equals(opts.keyword, 'foo "bar" baz')
endfunction

" Test: --limit validation (Issue #2)
function! s:suite.test_limit_validation_rejects_invalid() abort
  " Test invalid inputs
  let result1 = s:parse_args('--limit abc')
  call s:assert.equals(result1, {})

  let result2 = s:parse_args('--limit 10abc')
  call s:assert.equals(result2, {})

  let result3 = s:parse_args('--limit 0')
  call s:assert.equals(result3, {})
endfunction

function! s:suite.test_limit_validation_accepts_valid() abort
  let result = s:parse_args('--limit 100')
  call s:assert.equals(result.limit, 100)
endfunction

" Test multibyte character handling (Issue #3)
function! s:suite.test_multibyte_keyword() abort
  " Skip if strcharpart is not available (older Vim)
  if !exists('*strcharpart')
    return
  endif

  " Test double-quoted Japanese keyword
  let result = s:parse_args('"検索ワード"')
  call s:assert.equals(result.keyword, '検索ワード')
endfunction

function! s:suite.test_multibyte_keyword_with_ascii() abort
  " Skip if strcharpart is not available
  if !exists('*strcharpart')
    return
  endif

  " Test Japanese keyword mixed with ASCII
  let result = s:parse_args('foo "日本語 keyword" bar')
  call s:assert.equals(result.keyword, 'foo 日本語 keyword bar')
endfunction

function! s:suite.test_multibyte_project_name() abort
  " Skip if strcharpart is not available
  if !exists('*strcharpart')
    return
  endif

  " Test project name with multibyte characters
  let result = s:parse_args('--project "日本語プロジェクト"')
  call s:assert.equals(result.project, '日本語プロジェクト')
  call s:assert.equals(result.project_explicit, 1)
endfunction

function! s:suite.test_multibyte_unquoted() abort
  " Skip if strcharpart is not available
  if !exists('*strcharpart')
    return
  endif

  " Test unquoted multibyte keyword (no spaces)
  let result = s:parse_args('検索')
  call s:assert.equals(result.keyword, '検索')
endfunction

function! s:suite.test_multibyte_mixed_quotes() abort
  " Skip if strcharpart is not available
  if !exists('*strcharpart')
    return
  endif

  " Test mix of single and double quotes with multibyte
  let result = s:parse_args("'日本語' \"キーワード\"")
  call s:assert.equals(result.keyword, '日本語 キーワード')
endfunction

" Helper function to access internal parse_args
function! s:parse_args(args) abort
  return cc_history#command#parse_args_for_test(a:args)
endfunction
