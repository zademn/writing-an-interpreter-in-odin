package main

import "core:fmt"

builtin_len :: proc(args: ..Object) -> Object {
	if len(args) != 1 {
		return new_error("wrong number of arguments. got={}, want=1", len(args))
	}
	#partial switch arg in args[0].variant {
	case String:
		return Object{variant = Integer{value = len(arg.value)}}
	case Array:
		return Object{variant = Integer{value = len(arg.elements)}}
	case:
		return new_error("argument to `len` not supported, got {}", get_type(&args[0]))
	}
}

builtin_first :: proc(args: ..Object) -> Object {
	if len(args) != 1 {
		return new_error("wrong number of arguments. got={}, want=1", len(args))
	}
	if arr, ok := args[0].variant.(Array); ok {
		if len(arr.elements) > 0 {
			return arr.elements[0]
		}
		return Object{variant = NULL}
	} else {
		return new_error("argument to `first` must be ARRAY, got {}", get_type(&args[0]))
	}
}

builtin_last :: proc(args: ..Object) -> Object {
	if len(args) != 1 {
		return new_error("wrong number of arguments. got={}, want=1", len(args))
	}
	if arr, ok := args[0].variant.(Array); ok {
		if len(arr.elements) > 0 {
			return arr.elements[len(arr.elements) - 1]
		}
		return Object{variant = NULL}
	} else {
		return new_error("argument to `first` must be ARRAY, got {}", get_type(&args[0]))
	}
}


builtin_rest :: proc(args: ..Object) -> Object {
	if len(args) != 1 {
		return new_error("wrong number of arguments. got={}, want=1", len(args))
	}
	if arr, ok := args[0].variant.(Array); ok {
		if len(arr.elements) > 0 {
			new_elements := [dynamic]Object{}
			for e in arr.elements[1:] {
				append(&new_elements, e)
			}
			return Object{variant = Array{elements = new_elements}}
		}
		return Object{variant = NULL}
	} else {
		return new_error("argument to `first` must be ARRAY, got {}", get_type(&args[0]))
	}
}


builtin_push :: proc(args: ..Object) -> Object {
	if len(args) != 2 {
		return new_error("wrong number of arguments. got={}, want=1", len(args))
	}

	if arr, ok := args[0].variant.(Array); ok {
		new_elements := [dynamic]Object{}
		for e in arr.elements {
			append(&new_elements, e)
		}
		append(&new_elements, args[1])
		return Object{variant = Array{elements = new_elements}}
	} else {
		return new_error("argument to `first` must be ARRAY, got {}", get_type(&args[0]))
	}
}

builtin_puts :: proc(args: ..Object) -> Object {
	for &arg in args {
		fmt.println(inspect_object(&arg))
	}
	return Object{variant = NULL}
}
builtins :: proc(id: string) -> (builtin: Builtin, ok: bool) {
	switch id {
	case "len":
		return Builtin{builtin_len}, true
	case "first":
		return Builtin{builtin_first}, true
	case "last":
		return Builtin{builtin_last}, true
	case "rest":
		return Builtin{builtin_rest}, true
	case "push":
		return Builtin{builtin_push}, true
	case "puts":
		return Builtin{builtin_puts}, true
	}
	return Builtin{proc(args: ..Object) -> Object {return Object{variant = NULL}}}, false
}
