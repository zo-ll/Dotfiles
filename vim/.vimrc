set relativenumber

" Mouse in every mode: click to move, drag to select, wheel to scroll.
" ttymouse=sgr is needed because vim only detects SGR mouse reports for some
" TERM names, not tmux-256color or foot. SGR also works past column 223.
set mouse=a
set ttymouse=sgr

" fzf.vim
let mapleader = " "
nnoremap <leader>ff :Files<CR>
nnoremap <leader>fg :Rg<CR>
nnoremap <leader>fb :Buffers<CR>
nnoremap <leader>fh :History<CR>
