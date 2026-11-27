set nocompatible
filetype on
syntax enable

set autoindent
set nosmartindent
set tabstop=4
set shiftwidth=4
set expandtab

set ignorecase
set smartcase

set showmatch

set mouse=a

set ruler

set foldmethod=manual

augroup OSC52Yank
  autocmd!
  autocmd TextYankPost * if v:event.operator ==# 'y' | call writefile(["\e]52;c;" . substitute(system('base64', @"), '\n', '', 'g') . "\x07"], '/dev/tty', 'bS') | endif
augroup END

" 1. 插入模式下，快速输入 jk 返回普通模式
inoremap jk <Esc>

" 2. Leader 设置为空格，必须放在使用 <Leader> 的映射之前
let mapleader = ' '
nnoremap <Space> <Nop>

" 3. 普通模式下，空格 + 空格：切换当前窗口的显示换行
" 只改变显示，不会在文件中插入换行符
nnoremap <silent> <Leader><Space> :setlocal wrap!<CR>

" 告诉 Vim：终端发送的 Esc + 字母对应 Alt + 字母
execute "set <M-h>=\eh"
execute "set <M-j>=\ej"
execute "set <M-k>=\ek"
execute "set <M-l>=\el"

set ttimeout
set ttimeoutlen=100

" 普通模式：左 / 下 / 上 / 右
nnoremap <silent> <M-h> <C-w>h
nnoremap <silent> <M-j> <C-w>j
nnoremap <silent> <M-k> <C-w>k
nnoremap <silent> <M-l> <C-w>l

" 插入模式：退出插入模式并切换窗口
inoremap <silent> <M-h> <Esc><C-w>h
inoremap <silent> <M-j> <Esc><C-w>j
inoremap <silent> <M-k> <Esc><C-w>k
inoremap <silent> <M-l> <Esc><C-w>l

" 空格 + s：保存当前文件
nnoremap <silent> <Leader>s :write<CR>

" 空格 + Shift+s：保存所有已修改的文件
nnoremap <silent> <Leader>S :wall<CR>

" 打开文件浏览器
nnoremap <silent> <Leader>e :Ex<CR>

" 清空搜索
nnoremap <silent> <Leader>l :nohlsearch<CR>

nnoremap <silent> <Leader>j :bn<CR>
nnoremap <silent> <Leader>k :bp<CR>

" 必须放在 Leader 映射之前
let mapleader = ' '

" 判断是否为已加载、列入列表的普通文件 buffer
function! s:IsFileBuffer(buf) abort
  return bufloaded(a:buf)
        \ && buflisted(a:buf)
        \ && getbufvar(a:buf, '&buftype') ==# ''
        \ && getbufvar(a:buf, '&filetype') !=# 'netrw'
        \ && !empty(bufname(a:buf))
endfunction

function! s:SafeBufferDelete() abort
  let l:current = bufnr('%')

  " 不丢弃未保存的修改，也不先切换窗口
  if &modified
    echohl WarningMsg
    echom 'current buffer not saved, please save.'
    echohl None
    return
  endif

  " 优先使用上一次编辑的文件
  let l:target = bufnr('#')
  if l:target == l:current || !s:IsFileBuffer(l:target)
    let l:target = -1

    for l:buf in getbufinfo({'buflisted': 1})
      if l:buf.bufnr != l:current && s:IsFileBuffer(l:buf.bufnr)
        let l:target = l:buf.bufnr
        break
      endif
    endfor
  endif

  " 先替换当前窗口的 buffer，再删除原 buffer
  if l:target > 0
    execute 'buffer ' . l:target
  else
    enew
  endif

  execute 'bdelete ' . l:current
endfunction

nnoremap <silent> <Leader>w :call <SID>SafeBufferDelete()<CR>

" ============================================================
" Tokyo Night 风格：纯 Vim 配置，无需插件
" 请放在 .vimrc 末尾，避免被其他 colorscheme 设置覆盖
" ============================================================

set background=dark

" 真彩色：本机终端也需要支持
" if exists('+termguicolors')
"   set termguicolors
" endif

if exists('+termguicolors')
  let &t_8f = "\<Esc>[38;2;%lu;%lu;%lum"
  let &t_8b = "\<Esc>[48;2;%lu;%lu;%lum"
  set termguicolors
endif

" 使用 Vim 内置主题初始化，再覆盖配色
colorscheme default
unlet! g:colors_name

" 界面
highlight Normal       guifg=#c0caf5 guibg=#1a1b26 ctermfg=189 ctermbg=234 gui=NONE cterm=NONE
highlight NonText      guifg=#414868 guibg=#1a1b26 ctermfg=60  ctermbg=234
highlight EndOfBuffer  guifg=#414868 guibg=#1a1b26 ctermfg=60  ctermbg=234
highlight SpecialKey   guifg=#414868 guibg=#1a1b26 ctermfg=60  ctermbg=234

" 行号、当前行、分屏边框
highlight LineNr       guifg=#565f89 guibg=#1a1b26 ctermfg=60  ctermbg=234
highlight CursorLineNr guifg=#ff9e64 guibg=#292e42 ctermfg=179 ctermbg=235 gui=bold cterm=bold
highlight CursorLine   guibg=#292e42 ctermbg=235 gui=NONE cterm=NONE
highlight CursorColumn guibg=#292e42 ctermbg=235
highlight ColorColumn  guibg=#292e42 ctermbg=235
highlight SignColumn   guifg=#565f89 guibg=#1a1b26 ctermfg=60 ctermbg=234
highlight VertSplit    guifg=#414868 guibg=#1a1b26 ctermfg=60 ctermbg=234 gui=NONE cterm=NONE

" 选中、搜索、括号匹配
highlight Visual       guifg=NONE    guibg=#283457 ctermfg=NONE ctermbg=24 gui=NONE cterm=NONE
set hlsearch incsearch
highlight Search       guifg=#c0caf5 guibg=#3d59a1 ctermfg=189 ctermbg=61 gui=NONE cterm=NONE
highlight IncSearch    guifg=#1a1b26 guibg=#ff9e64 ctermfg=234 ctermbg=215 gui=NONE cterm=NONE
highlight! link CurSearch IncSearch
highlight MatchParen   guifg=#ff9e64 guibg=#292e42 ctermfg=215 ctermbg=235 gui=bold cterm=bold

" 状态栏、标签栏
highlight StatusLine   guifg=#c0caf5 guibg=#292e42 ctermfg=189 ctermbg=235 gui=NONE cterm=NONE
highlight StatusLineNC guifg=#565f89 guibg=#16161e ctermfg=60  ctermbg=233 gui=NONE cterm=NONE
highlight TabLine      guifg=#565f89 guibg=#16161e ctermfg=60  ctermbg=233 gui=NONE cterm=NONE
highlight TabLineSel   guifg=#7aa2f7 guibg=#292e42 ctermfg=111 ctermbg=235 gui=bold cterm=bold
highlight TabLineFill  guifg=#16161e guibg=#16161e ctermfg=233 ctermbg=233 gui=NONE cterm=NONE

" 补全菜单
highlight Pmenu        guifg=#c0caf5 guibg=#16161e ctermfg=189 ctermbg=233
highlight PmenuSel     guifg=#1a1b26 guibg=#7aa2f7 ctermfg=234 ctermbg=111 gui=NONE cterm=NONE
highlight PmenuSbar    guibg=#292e42 ctermbg=235
highlight PmenuThumb   guibg=#565f89 ctermbg=60
highlight WildMenu     guifg=#1a1b26 guibg=#7aa2f7 ctermfg=234 ctermbg=111 gui=NONE cterm=NONE

" 基础语法
highlight Comment      guifg=#565f89 ctermfg=60  gui=NONE cterm=NONE
highlight Constant     guifg=#ff9e64 ctermfg=215
highlight String       guifg=#20c080 ctermfg=149
highlight Character    guifg=#9ece6a ctermfg=149
highlight Number       guifg=#ff9e64 ctermfg=215
highlight Boolean      guifg=#ff9e64 ctermfg=215
highlight Float        guifg=#ff9e64 ctermfg=215

highlight Identifier   guifg=#c0caf5 ctermfg=189 gui=NONE cterm=NONE
highlight Function     guifg=#7aa2f7 ctermfg=111
highlight Statement    guifg=#bb9af7 ctermfg=141 gui=NONE cterm=NONE
highlight Conditional  guifg=#bb9af7 ctermfg=141
highlight Repeat       guifg=#bb9af7 ctermfg=141
highlight Label        guifg=#bb9af7 ctermfg=141
highlight Operator     guifg=#89ddff ctermfg=117
highlight Keyword      guifg=#bb9af7 ctermfg=141
highlight Exception    guifg=#bb9af7 ctermfg=141

highlight PreProc      guifg=#7dcfff ctermfg=117
highlight Include      guifg=#bb9af7 ctermfg=141
highlight Define       guifg=#bb9af7 ctermfg=141
highlight Macro        guifg=#7dcfff ctermfg=117
highlight Type         guifg=#2ac3de ctermfg=44 gui=NONE cterm=NONE
highlight StorageClass guifg=#bb9af7 ctermfg=141
highlight Structure    guifg=#2ac3de ctermfg=44
highlight Typedef      guifg=#2ac3de ctermfg=44

highlight Special      guifg=#7dcfff ctermfg=117
highlight Delimiter    guifg=#89ddff ctermfg=117
highlight Underlined   guifg=#7aa2f7 ctermfg=111 gui=underline cterm=underline
highlight Todo         guifg=#1a1b26 guibg=#e0af68 ctermfg=234 ctermbg=179 gui=bold cterm=bold
highlight Error        guifg=#f7768e guibg=NONE ctermfg=204 ctermbg=NONE gui=underline cterm=underline

" 提示、折叠、Diff
highlight ErrorMsg     guifg=#f7768e guibg=NONE ctermfg=204 ctermbg=NONE
highlight WarningMsg   guifg=#e0af68 ctermfg=179
highlight MoreMsg      guifg=#9ece6a ctermfg=149
highlight Question     guifg=#7aa2f7 ctermfg=111
highlight Directory    guifg=#7aa2f7 ctermfg=111
highlight Folded       guifg=#7aa2f7 guibg=#292e42 ctermfg=111 ctermbg=235
highlight FoldColumn   guifg=#565f89 guibg=#1a1b26 ctermfg=60 ctermbg=234
highlight DiffAdd      guibg=#20303b ctermbg=23 gui=NONE cterm=NONE
highlight DiffChange   guibg=#1f2231 ctermbg=235 gui=NONE cterm=NONE
highlight DiffDelete   guifg=#f7768e guibg=#37222c ctermfg=204 ctermbg=52 gui=NONE cterm=NONE
highlight DiffText     guibg=#394b70 ctermbg=60 gui=NONE cterm=NONE

" Vim 自带的 netrw 文件浏览器
highlight! link netrwDir Directory
highlight! link netrwClassify Directory
highlight! link netrwSymLink Special
highlight! link netrwExe String
highlight! link netrwComment Comment

" 显示行号、当前行和状态栏；不需要时可删除这三行
set number
set relativenumber
set cursorline
set laststatus=2

" 使用终端背景，保留文字颜色
highlight Normal       guibg=NONE ctermbg=NONE
highlight NonText      guibg=NONE ctermbg=NONE
highlight EndOfBuffer  guibg=NONE ctermbg=NONE
highlight SpecialKey   guibg=NONE ctermbg=NONE
highlight LineNr       guibg=NONE ctermbg=NONE
highlight CursorLineNr guibg=NONE ctermbg=NONE
highlight SignColumn   guibg=NONE ctermbg=NONE
highlight FoldColumn   guibg=NONE ctermbg=NONE
highlight VertSplit    guibg=NONE ctermbg=NONE

" ============================================================
" Markdown：内置高亮 + 简单阅读效果，无需插件
" ============================================================

filetype on

" Markdown 代码块内的语法高亮
" 例如：```python、```bash、```json
let g:markdown_fenced_languages = [
      \ 'python',
      \ 'bash=sh',
      \ 'sh',
      \ 'javascript',
      \ 'js=javascript',
      \ 'json',
      \ 'html',
      \ 'css',
      \ 'yaml',
      \ 'c',
      \ 'cpp',
      \ 'lua',
      \ 'vim'
      \ ]

" 启用内置的 Markdown 标记隐藏功能
let g:markdown_syntax_conceal = 1

augroup MarkdownSettings
  autocmd!

  " 确保识别为 Markdown
  autocmd BufRead,BufNewFile *.md,*.markdown setlocal filetype=markdown

  " 长段落只在显示时换行，不修改文件内容
  autocmd FileType markdown setlocal wrap linebreak

  " 隐藏部分语法标记；光标所在行显示标记，方便编辑
  if has('conceal')
    autocmd FileType markdown setlocal conceallevel=2 concealcursor=nc
  endif
augroup END

" 标题：沿用 Tokyo Night 配色，背景保持透明
highlight markdownH1 guifg=#7aa2f7 ctermfg=111 gui=bold cterm=bold
highlight markdownH2 guifg=#bb9af7 ctermfg=141 gui=bold cterm=bold
highlight markdownH3 guifg=#9ece6a ctermfg=149 gui=bold cterm=bold
highlight markdownH4 guifg=#e0af68 ctermfg=179 gui=bold cterm=bold
highlight markdownH5 guifg=#ff9e64 ctermfg=215 gui=bold cterm=bold
highlight markdownH6 guifg=#7dcfff ctermfg=117 gui=bold cterm=bold

" 强调、链接和代码
highlight markdownBold       gui=bold cterm=bold
highlight markdownItalic     gui=italic cterm=italic
highlight markdownBoldItalic gui=bold,italic cterm=bold,italic

" highlight! link markdownCode String
highlight markdownCode guifg=#2ab6c6 guibg=#052525 ctermfg=NONE
" highlight! link markdownCodeBlock String
highlight markdownCodeBlock guifg=NONE guibg=NONE ctermfg=NONE

highlight! link markdownCodeDelimiter Comment
highlight! link markdownHeadingDelimiter Comment
highlight! link markdownListMarker Statement
highlight! link markdownOrderedListMarker Statement
highlight! link markdownBlockquote Comment
highlight! link markdownLinkText Underlined
highlight! link markdownUrl Underlined

" 始终显示顶部栏
set showtabline=2

function! BufferLine() abort
  let l:line = ''

  for l:buf in getbufinfo({'buflisted': 1})
    " 当前 buffer 使用选中颜色
    let l:line .= l:buf.bufnr == bufnr('%')
    \ ? '%#TabLineSel#' : '%#TabLine#'

    let l:name = empty(l:buf.name)
    \ ? '[No Name]' : fnamemodify(l:buf.name, ':t')

    " 转义文件名中的 %，避免被当作格式符
    let l:name = substitute(l:name, '%', '%%', 'g')

    let l:line .= ' ' . l:buf.bufnr . ':' . l:name
    \ . (l:buf.changed ? ' [+]' : '') . ' '
  endfor

  return l:line . '%#TabLineFill#%='
endfunction

set tabline=%!BufferLine()

" 允许保留未保存的 buffer 并切换
set hidden

" F2：切换粘贴模式，在普通模式和插入模式下均可使用
set pastetoggle=<F2>
set showmode

" 启用终端粘贴识别，避免将粘贴内容当作逐字输入
if !has('gui_running') && exists('&t_BE')
  let &t_PS = "\<Esc>[200~"
  let &t_PE = "\<Esc>[201~"
  let &t_BE = "\<Esc>[?2004h"
  let &t_BD = "\<Esc>[?2004l"
endif

" 修正旧版 netrw 的 - 映射末尾多余空格
function! s:FixNetrwParentMap() abort
  if &filetype ==# 'netrw'
    nmap <buffer> <silent> - <Plug>NetrwBrowseUpDir
  endif
endfunction

augroup FixNetrwParentMap
  autocmd!
  autocmd FileType netrw call <SID>FixNetrwParentMap()
  autocmd BufEnter * call <SID>FixNetrwParentMap()
augroup END

call s:FixNetrwParentMap()

" Tab 补全时显示候选列表
set wildmenu
set wildmode=list:longest,full
