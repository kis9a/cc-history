scriptencoding utf-8
" internal/io.vim - I/O utilities for reading files

" Cache tail availability (-1: unknown, 0: unavailable, 1: available)
" This avoids repeated tail calls in environments where tail fails
let s:tail_available = -1

" File size threshold for using tail (bytes)
" Files smaller than this use pure VimScript (faster for small files due to process overhead)
" Default: 1MB (1048576 bytes)
let s:tail_threshold = get(g:, 'cc_history_tail_threshold', 1048576)

let s:save_cpo = &cpoptions
set cpoptions&vim

" Read last N lines from file (tail-like behavior)
" JSONL files are append-only: newest messages at END, so we read from tail
" Uses external tail for large files (>=1MB), VimScript for small files
" Args: filepath (string), max_lines (number, 0=unlimited)
" Returns: List of lines, or empty list on error
" See CLAUDE.md for detailed tail reading strategy and performance notes
function! cc_history#internal#io#read_tail_lines(filepath, max_lines) abort
  " max_lines <= 0 means unlimited
  if a:max_lines <= 0
    try
      return readfile(a:filepath)
    catch
      return []
    endtry
  endif

  " Check file size - use VimScript for small files (faster than spawning tail)
  let file_size = getfsize(a:filepath)
  if file_size < 0
    return []  " File not readable
  endif
  
  if file_size < s:tail_threshold
    " Small file: VimScript is faster than external process spawn
    try
      let all_lines = readfile(a:filepath)
      let total = len(all_lines)
      if total > a:max_lines
        return all_lines[-a:max_lines :]
      endif
      return all_lines
    catch
      return []
    endtry
  endif

  " Large file: Try tail if available and not previously failed
  if s:tail_available == -1
    " First time: detect tail availability
    if executable('tail')
      let s:tail_available = 1
    else
      let s:tail_available = 0
    endif
  endif

  if s:tail_available == 1
    try
      " Use list form if supported (safer)
      if has('patch-8.1.0519') || has('nvim-0.4.0')
        let result = systemlist(['tail', '-n', string(a:max_lines), a:filepath])
      else
        " Fallback: string form with shellescape
        let cmd = 'tail -n ' . a:max_lines . ' ' . shellescape(a:filepath)
        let result = systemlist(cmd)
      endif

      if v:shell_error == 0 && !empty(result)
        return result
      else
        " tail failed - disable it for future calls in this session
        let s:tail_available = 0
      endif
    catch
      " tail failed - disable it for future calls in this session
      let s:tail_available = 0
    endtry
  endif

  " Fallback: VimScript-only (slower but always works)
  try
    let all_lines = readfile(a:filepath)
    let total = len(all_lines)
    if total > a:max_lines
      return all_lines[-a:max_lines :]
    endif
    return all_lines
  catch
    return []
  endtry
endfunction

let &cpoptions = s:save_cpo
unlet s:save_cpo
