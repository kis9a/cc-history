scriptencoding utf-8
" deps/cmd.vim - External command execution layer

let s:save_cpo = &cpoptions
set cpoptions&vim

" Cache for systemlist list form support detection (-1: unknown, 0: not supported, 1: supported)
let s:systemlist_supports_list = -1

" Run external command with error handling and stub injection support
"
" Arguments:
"   argv: List of command and arguments (e.g., ['git', 'status'])
"         OR String command (fallback, less safe)
"   opts: Optional dict with keys:
"         - cwd: Change directory before running command (only for git commands)
"         - silent: Suppress error messages (default: 0)
"
" Returns: dict with structure:
"   {
"     ok: 1 if success (exit code 0), 0 otherwise,
"     code: exit code (v:shell_error),
"     stdout: list of output lines,
"     stderr: '' (not captured in this implementation)
"   }
"
" Stub injection point: g:cc_history_cmd_runner
"   If defined, calls g:cc_history_cmd_runner(argv, opts) instead of systemlist()
"   Useful for testing without real command execution
function! cc_history#deps#cmd#run(argv, ...) abort
  let opts = get(a:, 1, {})

  " Stub injection for testing
  if exists('g:cc_history_cmd_runner') && type(g:cc_history_cmd_runner) == type(function('tr'))
    return call(g:cc_history_cmd_runner, [a:argv, opts])
  endif

  " Handle both list and string form
  let is_list = type(a:argv) == type([])

  if is_list && empty(a:argv)
    return {
          \ 'ok': 0,
          \ 'code': 1,
          \ 'stdout': [],
          \ 'stderr': 'Empty command'
          \ }
  endif

  " Check if command is executable (only for list form)
  if is_list && !executable(a:argv[0])
    let msg = 'Command not found: ' . a:argv[0]
    if !get(opts, 'silent', 0)
      call cc_history#compat#warn('cc_history: ' . msg)
    endif
    return {
          \ 'ok': 0,
          \ 'code': 127,
          \ 'stdout': [],
          \ 'stderr': msg
          \ }
  endif

  " Detect systemlist list form support (cache result)
  if s:systemlist_supports_list ==# -1
    try
      call systemlist(['echo', 'test'])
      let s:systemlist_supports_list = 1
    catch
      let s:systemlist_supports_list = 0
    endtry
  endif

  " Execute command
  let stdout = []
  if is_list
    if s:systemlist_supports_list
      " Use list form (safer, no shell escaping needed)
      let stdout = systemlist(a:argv)
    else
      " Fallback to string form with shellescape
      let cmd_parts = map(copy(a:argv), 'shellescape(v:val)')
      let cmd = join(cmd_parts, ' ')
      " Redirect stderr to suppress error output
      let cmd .= ' 2>/dev/null'
      let stdout = systemlist(cmd)
    endif
  else
    " String form (less safe, but supported for compatibility)
    let stdout = systemlist(a:argv)
  endif

  let exit_code = v:shell_error
  let ok = (exit_code == 0)

  return {
        \ 'ok': ok,
        \ 'code': exit_code,
        \ 'stdout': stdout,
        \ 'stderr': ''
        \ }
endfunction

let &cpoptions = s:save_cpo
unlet s:save_cpo
