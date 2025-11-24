package main

import "core:fmt"
import "core:strings"

NULL_OBJ :: "NULL"
INTEGER_OBJ :: "INTEGER"
BOOLEAN_OBJ :: "BOOLEAN"
RETURN_OBJ :: "RETURN_VALUE"
ERROR_OBJ :: "ERROR"
FUNCTION_OBJ :: "FUNCTION"
STRING_OBJ :: "STRING"


ObjectType :: distinct string

Object :: struct {
	type:    ObjectType,
	variant: union {
		Integer,
		Null,
		Boolean,
		ReturnValue,
		String,
		Error,
		Function,
		Empty,
	},
}
inspect_object :: proc(obj: ^Object) -> string {
	switch &v in obj.variant {
	case Integer:
		return inspect_integer(&v)
	case Null:
		return inspect_null(&v)
	case Boolean:
		return inspect_boolean(&v)
	case ReturnValue:
		return inspect_return(&v)
	case Error:
		return inspect_error(&v)
	case Function:
		return inspect_function(&v)
	case String:
		return inspect_string(&v)
	case Empty:
		return ""
	case:
		return ""
	}
}

delete_object :: proc(obj: ^Object) {
	switch &v in obj.variant {
	case ReturnValue:
		delete_object(v.value)
		free(v.value)
	case Integer, Null, Boolean, Empty, Error, Function, String:
	}
}

get_type :: proc(obj: ^Object) -> ObjectType {
	switch v in obj.variant {
	case Boolean:
		return BOOLEAN_OBJ
	case Integer:
		return INTEGER_OBJ
	case Null:
		return NULL_OBJ
	case Error:
		return ERROR_OBJ
	case ReturnValue:
		return RETURN_OBJ
	case Function:
		return FUNCTION_OBJ
	case String:
		return STRING_OBJ
	case Empty:
		return ""
	case:
		return ""
	}
}

Error :: struct {
	value: string,
}
inspect_error :: proc(obj: ^Error) -> string {
	return fmt.tprintf("ERROR: {}", obj.value)
}

new_error :: proc(format: string, args: ..any) -> Object {
	return Object{variant = Error{value = fmt.tprintf(format, ..args)}}
}
Empty :: struct {}

Integer :: struct {
	value: int,
}

inspect_integer :: proc(obj: ^Integer) -> string {
	return fmt.tprint(obj.value)
}

Null :: struct {}
inspect_null :: proc(obj: ^Null) -> string {
	return "null"
}

Boolean :: struct {
	value: bool,
}

inspect_boolean :: proc(obj: ^Boolean) -> string {
	return fmt.tprint(obj.value)
}

ReturnValue :: struct {
	value: ^Object,
}
inspect_return :: proc(obj: ^ReturnValue) -> string {
	return inspect_object(obj.value)
}


Function :: struct {
	parameters: [dynamic]^Identifier,
	body:       ^BlockStatement,
	env:        ^Environment,
}

inspect_function :: proc(obj: ^Function) -> string {
	params := [dynamic]string{}
	defer delete(params)
	for &p in obj.parameters {
		append_elem(&params, to_string(p))
	}
	s := strings.join(params[:], ", ")
	defer delete(s)
	body := to_string(obj.body)
	defer delete(body)
	return fmt.tprintf("fn ({}), {}", s, body)
}

String :: struct {
	value: string,
}

inspect_string :: proc(obj: ^String) -> string {
	return obj.value
}
