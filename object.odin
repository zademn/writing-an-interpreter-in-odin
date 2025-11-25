package main

import "core:fmt"
import "core:hash"
import "core:strings"

NULL_OBJ :: "NULL"
INTEGER_OBJ :: "INTEGER"
BOOLEAN_OBJ :: "BOOLEAN"
RETURN_OBJ :: "RETURN_VALUE"
ERROR_OBJ :: "ERROR"
FUNCTION_OBJ :: "FUNCTION"
STRING_OBJ :: "STRING"
BUILTIN_OBJ :: "BUILTIN"
ARRAY_OBJ :: "ARRAY"
HASH_OBJ :: "HASH"


ObjectType :: distinct string

Object :: struct {
	type:    ObjectType,
	variant: union {
		Integer,
		Null,
		Boolean,
		ReturnValue,
		String,
		Array,
		Error,
		Function,
		Builtin,
		Hash,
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
	case Builtin:
		return inspect_builtin(&v)
	case Array:
		return inspect_array(&v)
	case Hash:
		return inspect_hash(&v)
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
	case Integer, Null, Boolean, Empty, Error, Function, String, Builtin, Array, Hash:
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
	case Builtin:
		return BUILTIN_OBJ
	case Array:
		return ARRAY_OBJ
	case Hash:
		return HASH_OBJ
	case Empty:
		return ""
	case:
		return ""
	}
}

hash_object :: proc(obj: ^Object) -> (key: HashKey, ok: bool) {
	#partial switch &v in obj.variant {
	case Boolean:
		return hash_bool(&v), true
	case Integer:
		return hash_int(&v), true
	case String:
		return hash_string(&v), true
	case:
		return HashKey{-1}, false
	}
}

HashKey :: struct {
	// type:  ObjectType,
	value: int,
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
hash_int :: proc(obj: ^Integer) -> HashKey {return HashKey{obj.value}}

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
hash_bool :: proc(obj: ^Boolean) -> HashKey {return HashKey{1 if obj.value else 0}}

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

hash_string :: proc(obj: ^String) -> HashKey {
	return HashKey{int(hash.murmur32(transmute([]u8)obj.value))}
}
inspect_string :: proc(obj: ^String) -> string {
	return obj.value
}

Builtin :: struct {
	fn: proc(args: ..Object) -> Object,
}

inspect_builtin :: proc(obj: ^Builtin) -> string {
	return "builtin function"
}

Array :: struct {
	elements: [dynamic]Object,
}


inspect_array :: proc(obj: ^Array) -> string {
	elements := [dynamic]string{}
	defer delete(elements)
	for &e in obj.elements {
		append_elem(&elements, inspect_object(&e))
	}
	s := strings.join(elements[:], ", ")
	defer delete(s)
	return fmt.tprintf("[{}]", s)
}

HashPair :: struct {
	key:   Object,
	value: Object,
}

Hash :: struct {
	pairs: map[HashKey]HashPair,
}

inspect_hash :: proc(obj: ^Hash) -> string {
	pairs := [dynamic]string{}
	defer delete(pairs)
	for _, &pair in obj.pairs {
		append_elem(
			&pairs,
			fmt.tprintf("{}: {}", inspect_object(&pair.key), inspect_object(&pair.value)),
		)
	}
	s := strings.join(pairs[:], ", ")
	defer delete(s)
	return fmt.tprintf("{{{}}}", s)
}
hash_obj :: proc {
	hash_bool,
	hash_int,
	hash_string,
}
