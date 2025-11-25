#+feature dynamic-literals
package main

import "core:fmt"
import "core:log"
import "core:strings"

NULL :: Null{}
TRUE :: Boolean {
	value = true,
}
FALSE :: Boolean {
	value = false,
}

// Eval functions

eval :: proc(node: Node, env: ^Environment) -> Object {
	switch &n in node.variant {
	case Program:
		return eval_program(&n, env)
	case Statement:
		switch stmt in n.variant {
		case ExpressionStatement:
			return eval(Node{stmt.expression}, env)
		case LetStatement:
			val := eval(Node{stmt.value}, env)
			if _, ok := val.variant.(Error); ok {
				return val
			}
			set(env, stmt.name.value, val)
		case ReturnStatement:
			val := eval(Node{stmt.return_value}, env)
			if v, ok := val.variant.(Error); ok {
				// return val^
				return Object{variant = v}
			}
			return Object{variant = ReturnValue{value = new_clone(val)}}
		}
	case BlockStatement:
		return eval_block_statement(&n, env)
	case Expression:
		switch &expr in n.variant {
		case IntegerLiteral:
			return Object{variant = Integer{value = expr.value}}
		case BooleanLiteral:
			return Object{variant = TRUE if expr.value else FALSE}
		case PrefixExpression:
			right := eval(Node{expr.right^}, env)
			if v, ok := right.variant.(Error); ok {
				return Object{variant = v}
			}
			return eval_prefix_expression(expr.operator, &right, env)
		case InfixExpression:
			left := eval(Node{expr.left^}, env)
			if v, ok := left.variant.(Error); ok {
				return left
			}
			right := eval(Node{expr.right^}, env)
			if v, ok := right.variant.(Error); ok {
				return right
			}
			return eval_infix_expression(expr.operator, &left, &right, env)
		case IfExpression:
			return eval_if_expression(expr, env)
		case Identifier:
			return eval_identifier(expr, env)
		case FunctionLiteral:
			return Object {
				variant = Function{parameters = expr.parameters, body = expr.body, env = env},
			}
		case CallExpression:
			fn := eval(Node{expr.fn^}, env)
			if v, ok := fn.variant.(Error); ok {
				return fn
			}
			args := eval_expresssions(expr.args[:], env)
			defer delete(args)
			if len(args) == 1 {
				if _, ok := args[0].variant.(Error); ok {
					return args[0]
				}
			}
			return apply_function(fn, args[:])
		case StringLiteral:
			return Object{variant = String{value = expr.value}}
		case ArrayLiteral:
			elements := eval_expresssions(expr.elements[:], env)
			if len(elements) == 1 {
				if _, ok := elements[0].variant.(Error); ok {
					return elements[0]
				}
			}
			return Object{variant = Array{elements = elements}}
		case IndexExpression:
			left := eval(Node{expr.left^}, env)
			if v, ok := left.variant.(Error); ok {
				return Object{variant = v}
			}
			index := eval(Node{expr.index^}, env)
			if v, ok := index.variant.(Error); ok {
				return Object{variant = v}
			}
			return eval_index_expression(&left, &index)
		case HashLiteral:
			return eval_hash(&expr, env)
		case ErrorExpr:
		}

	}
	return Object{variant = Empty{}}
}

eval_program :: proc(program: ^Program, env: ^Environment) -> Object {
	res: Object
	for stmt in program.statements {
		res = eval(Node{stmt}, env)
		#partial switch v in res.variant {
		case ReturnValue:
			ret := v.value
			free(v.value)
			return ret^
		case Error:
			return res
		}
	}
	return res
}

eval_block_statement :: proc(block: ^BlockStatement, env: ^Environment) -> Object {
	res: Object
	for stmt in block.statements {
		res = eval(Node{stmt}, env)
		// Don't unwrap to pass the result above. Only eval_program unraps.
		#partial switch v in res.variant {
		case ReturnValue, Error:
			return res
		}
	}
	return res
}

eval_prefix_expression :: proc(operator: PrefixOp, right: ^Object, env: ^Environment) -> Object {
	switch operator {
	case .BANG:
		#partial switch v in right.variant {
		case Boolean:
			return Object{variant = FALSE} if v.value else Object{variant = TRUE}
		case Integer:
			return Object{variant = FALSE}
		case:
			return new_error("unknown operator: {}{}", operator, get_type(right))
		}
	case .MINUS:
		switch v in right.variant {
		case Integer:
			return Object{variant = Integer{value = -v.value}}
		case Boolean, Null, Empty, ReturnValue, Error, Function, String, Builtin, Array, Hash:
			return new_error("unknown operator: {}{}", to_string(operator), get_type(right))
		}
	case:
		return new_error("unknown operator: {}{}", to_string(operator), get_type(right))
	}
	return Object{}
}

eval_infix_expression :: proc(
	operator: InfixOp,
	left, right: ^Object,
	env: ^Environment,
) -> Object {
	l_int, l_ok := left.variant.(Integer)
	r_int, r_ok := right.variant.(Integer)
	switch {
	case get_type(left) != get_type(right):
		return new_error(
			"type mismatch: {} {} {}",
			get_type(left),
			to_string(operator),
			get_type(right),
		)
	case l_ok && r_ok:
		return eval_int_infix_expression(operator, l_int, r_int, env)
	case operator == InfixOp.EQ:
		l_bool, l_bool_ok := left.variant.(Boolean)
		assert(l_bool_ok)
		r_bool, r_bool_ok := right.variant.(Boolean)
		assert(r_bool_ok)
		return Object{variant = Boolean{l_bool.value == r_bool.value}}
	case operator == InfixOp.NOT_EQ:
		l_bool, l_bool_ok := left.variant.(Boolean)
		assert(l_bool_ok)
		r_bool, r_bool_ok := right.variant.(Boolean)
		assert(r_bool_ok)
		return Object{variant = Boolean{l_bool.value != r_bool.value}}
	case get_type(left) == STRING_OBJ && get_type(right) == STRING_OBJ:
		if operator == InfixOp.PLUS {
			l_val := left.variant.(String).value
			r_val := right.variant.(String).value
			// TODO: Fix leak here
			return Object{variant = String{value = strings.concatenate({l_val, r_val})}}
		} else {
			return new_error(
				"unknown operator: {} {} {}",
				get_type(left),
				to_string(operator),
				get_type(right),
			)
		}
	case:
		return new_error(
			"unknown operator: {} {} {}",
			get_type(left),
			to_string(operator),
			get_type(right),
		)
	}
}

eval_int_infix_expression :: proc(
	operator: InfixOp,
	left, right: Integer,
	env: ^Environment,
) -> Object {
	// l_val :=
	switch operator {
	case .PLUS:
		return Object{variant = Integer{left.value + right.value}}
	case .MINUS:
		return Object{variant = Integer{left.value - right.value}}
	case .PRODUCT:
		return Object{variant = Integer{left.value * right.value}}
	case .DIVIDE:
		return Object{variant = Integer{left.value / right.value}}
	case .LT:
		return Object{variant = Boolean{left.value < right.value}}
	case .GT:
		return Object{variant = Boolean{left.value > right.value}}
	case .EQ:
		return Object{variant = Boolean{left.value == right.value}}
	case .NOT_EQ:
		return Object{variant = Boolean{left.value != right.value}}
	case .ERR:
		return new_error(
			"unknown operator: {} {} {}",
			get_type(&Object{variant = left}),
			to_string(operator),
			get_type(&Object{variant = right}),
		)
	case:
		return new_error(
			"unknown operator: {} {} {}",
			get_type(&Object{variant = left}),
			to_string(operator),
			get_type(&Object{variant = right}),
		)
	}
}

is_truthy :: proc(obj: Object) -> bool {
	// We only return false when we encounter null or false
	#partial switch v in obj.variant {
	case Boolean:
		return v.value
	case Null:
		return false
	case:
		return true
	}
}

eval_if_expression :: proc(expr: IfExpression, env: ^Environment) -> Object {
	condition := eval(Node{expr.condition^}, env)
	if v, ok := condition.variant.(Error); ok {
		return Object{variant = v}
	}
	if is_truthy(condition) {
		return eval(Node{expr.consequence^}, env)
	} else if expr.alternative != nil {
		return eval(Node{expr.alternative^}, env)
	} else {
		return Object{variant = NULL}
	}
}

eval_identifier :: proc(id: Identifier, env: ^Environment) -> Object {
	if val, ok := get(env, id.value); ok {
		return val
	}
	if builtin, ok := builtins(id.value); ok {
		return Object{variant = builtin}
	}
	return new_error("identifier not found: {}", id.value)
}

eval_expresssions :: proc(exprs: []^Expression, env: ^Environment) -> [dynamic]Object {
	result := [dynamic]Object{}
	for expr in exprs {
		val := eval(Node{expr^}, env)
		if v, ok := val.variant.(Error); ok {
			return [dynamic]Object{val}
		}

		append(&result, val)
	}
	return result
}

eval_index_expression :: proc(left, index: ^Object) -> Object {
	switch {
	case get_type(left) == ARRAY_OBJ && get_type(index) == INTEGER_OBJ:
		idx := index.variant.(Integer).value
		obj_arr := left.variant.(Array)
		if idx < 0 || idx > len(obj_arr.elements) - 1 {
			return Object{variant = NULL}
		}
		return obj_arr.elements[idx]
	case get_type(left) == HASH_OBJ:
		index := index
		hash_obj := left.variant.(Hash)
		key, ok := hash_object(index)
		if !ok do return new_error("unusable as hash key: {}", get_type(index))
		pair, ok2 := hash_obj.pairs[key]
		if !ok2 do return Object{variant = NULL}
		return pair.value
	case:
		return new_error("index operator not supported: {}", get_type(left))
	}
}

apply_function :: proc(fn_obj: Object, args: []Object) -> Object {
	fn_obj := fn_obj
	#partial switch &v in fn_obj.variant {
	case Function:
		extended_env := extend_fn_env(&v, args)
		res := eval(Node{v.body^}, extended_env)
		if return_val, ret_ok := res.variant.(ReturnValue); ret_ok {
			return return_val.value^
		}
		return res
	case Builtin:
		return v.fn(..args)
	case:
		return new_error("not a function: {}", get_type(&fn_obj))
	}
}

extend_fn_env :: proc(fn: ^Function, args: []Object) -> ^Environment {
	env := Environment {
		outer = fn.env,
	}
	append_elem(&fn.env.inners, &env)
	// log.debugf("param.value = {}", fn.parameters[:])
	// fmt.printfln("param.value = {}", fn.parameters[:])

	for param, i in fn.parameters {
		// fmt.printfln("param.value = {}", param.value)
		// fmt.printfln("args[{}] = {}", i, args[i])
		// log.debugf("param.value = {}", param.value)
		// log.debugf("args[{}] = {}", i, args[i])
		set(&env, param.value, args[i])
	}
	// log.debugf("param.value = {}", fn.env)
	return new_clone(env)
}

eval_hash :: proc(h: ^HashLiteral, env: ^Environment) -> Object {
	pairs: map[HashKey]HashPair

	for &key_expr, i in h.keys {
		val_expr := h.values[i]
		key := eval(Node{key_expr}, env)
		if v, ok := key.variant.(Error); ok {
			return key
		}
		hashed, ok := hash_object(&key)
		if !ok do return new_error("unusable as hash key: {}", get_type(&key))
		value := eval(Node{val_expr}, env)
		if v, ok := value.variant.(Error); ok {
			return value
		}
		pairs[hashed] = HashPair {
			key   = key,
			value = value,
		}
	}
	return Object{variant = Hash{pairs = pairs}}
}
