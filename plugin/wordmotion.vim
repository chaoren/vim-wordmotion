if exists('g:loaded_wordmotion')
	finish
endif
let g:loaded_wordmotion = 1

let s:save_cpo = &cpoptions
set cpoptions&vim

let s:FLAGS = {'w': '', 'e': 'e', 'b': 'b', 'ge': 'be'}
let s:INNER = {'aw': 0, 'iw': 1}

if !exists('s:existing')
	let s:existing = []
endif

function! s:clear_existing() abort
	for l:entry in s:existing
		let l:map = maparg(l:entry.lhs, l:entry.mode, 0, 1)
		if !empty(l:map) && !l:map.buffer && l:map.rhs ==# l:entry.rhs
			execute l:entry.mode . 'unmap' l:entry.lhs
		endif
	endfor
	let s:existing = []
endfunction

function! s:define_map(mode, cmd, flags, lhs, rhs) abort
	if empty(a:lhs)
		return
	endif
	let l:parts = [a:mode . a:cmd] + (empty(a:flags) ? [] : [a:flags]) + [a:lhs, a:rhs]
	execute join(l:parts, ' ')
	call add(s:existing, {'mode': a:mode, 'lhs': a:lhs, 'rhs': a:rhs})
endfunction

function! s:setup() abort
	if exists('*wordmotion#init')
		call wordmotion#init()
	endif

	call s:clear_existing()

	let l:prefix = get(g:, 'wordmotion_prefix', '')
	let l:mappings = get(g:, 'wordmotion_mappings', {})
	let l:uspaces = get(g:, 'wordmotion_uppercase_spaces', [])
	if exists('g:wordmotion_nomap')
		let l:nomap = g:wordmotion_nomap
	else
		let l:nomap = get(g:, 'wordmotion_disable_default_mappings', 0)
	endif

	let l:motions = ['w', 'e', 'b', 'ge']
	if !empty(l:uspaces)
		let l:motions += ['W', 'E', 'B', 'gE']
	endif

	for l:motion in l:motions
		let l:plug = '<Plug>WordMotion_' . l:motion
		let l:flags = s:FLAGS[tolower(l:motion)]
		let l:is_upper = l:motion =~# '\u'
		for l:mode in ['n', 'x', 'o']
			let l:rhs = printf("<Cmd>call wordmotion#motion(v:count1, '%s', '%s', %d, [])<CR>", l:mode, l:flags, l:is_upper)
			call s:define_map(l:mode, 'noremap', '', l:plug, l:rhs)
			if !l:nomap
				let l:lhs = get(l:mappings, l:motion, l:prefix . l:motion)
				call s:define_map(l:mode, 'map', '', l:lhs, l:plug)
			endif
		endfor
	endfor

	let l:objects = ['aw', 'iw']
	if !empty(l:uspaces)
		let l:objects += ['aW', 'iW']
	endif

	for l:obj in l:objects
		let l:plug = '<Plug>WordMotion_' . l:obj
		let l:is_inner = s:INNER[tolower(l:obj)]
		let l:is_upper = l:obj =~# '\u'
		for l:mode in ['x', 'o']
			let l:rhs = printf("<Cmd>call wordmotion#object(v:count1, '%s', %d, %d)<CR>", l:mode, l:is_inner, l:is_upper)
			call s:define_map(l:mode, 'noremap', '', l:plug, l:rhs)
			if !l:nomap
				let l:default_lhs = l:obj[0] . l:prefix . l:obj[1]
				let l:lhs = get(l:mappings, l:obj, l:default_lhs)
				call s:define_map(l:mode, 'map', '', l:lhs, l:plug)
			endif
		endfor
	endfor

	let l:cwords = ['<C-R><C-W>']
	if !empty(l:uspaces)
		let l:cwords += ['<C-R><C-A>']
	endif

	for l:key in l:cwords
		let l:plug = '<Plug>WordMotion_' . l:key
		let l:is_upper = l:key ==# '<C-R><C-A>'
		let l:rhs = printf('wordmotion#current(%d)', l:is_upper)
		call s:define_map('c', 'noremap', '<expr>', l:plug, l:rhs)
		if !l:nomap
			let l:lhs = get(l:mappings, l:key, l:key)
			call s:define_map('c', 'map', '', l:lhs, l:plug)
		endif
	endfor
endfunction

try
	call s:setup()
finally
	let &cpoptions = s:save_cpo
	unlet s:save_cpo
endtry
