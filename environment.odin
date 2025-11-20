package main

import "core:fmt"
import "core:strings"
Environment :: struct {
	store: map[string]Object,
}

get :: proc(e: ^Environment, name: string) -> (Object, bool) {
	return e.store[name]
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
}
