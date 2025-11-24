package main

import "core:fmt"
import "core:strings"
Environment :: struct {
	store:  map[string]Object,
	outer:  ^Environment,
	inners: [dynamic]^Environment,
}

get :: proc(e: ^Environment, name: string) -> (obj: Object, ok: bool) {
	obj, ok = e.store[name]
	if !ok && e.outer != nil {
		obj, ok = get(e.outer, name)
	}
	return obj, ok
}

set :: proc(e: ^Environment, name: string, val: Object) -> Object {
	e.store[strings.clone(name)] = val
	return val
}

delete_env :: proc(e: ^Environment) {
	for key in e.store {
		delete(key)
	}
	delete(e.store)
	// for &env in e.inners do if env != nil {
	// 	delete_env(env)
	// }
	delete(e.inners)
}
