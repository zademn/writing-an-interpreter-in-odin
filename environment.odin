package main

Environment :: struct {
	store: map[string]Object,
}

get :: proc(e: ^Environment, name: string) -> (Object, bool) {
	return e.store[name]
}

set :: proc(e: ^Environment, name: string, val: Object) -> Object {
	e.store[name] = val
	return val
}
