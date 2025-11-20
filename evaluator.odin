package main

import "core:fmt"
import "core:log"
import "core:text/regex/virtual_machine"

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
			if v, ok := val.variant.(Error); ok {
				return Object{variant = v}
			}
			set(env, stmt.name.value, val)
		case ReturnStatement:
			val := new_clone(eval(Node{stmt.return_value}, env))
			if v, ok := val.variant.(Error); ok {
				defer free(val)
				return Object{variant = v}
			}
			return Object{variant = ReturnValue{value = val}}
		}
	case BlockStatement:
		return eval_block_statement(&n, env)
	case Expression:
		switch expr in n.variant {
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
				return Object{variant = v}
			}
			right := eval(Node{expr.right^}, env)
			if v, ok := right.variant.(Error); ok {
				return Object{variant = v}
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
		case CallExpression, ErrorExpr:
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
		case Boolean, Null, Empty, ReturnValue, Error, Function:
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
		l_bool, l_ok := left.variant.(Boolean)
		assert(l_ok)
		r_bool, r_ok := right.variant.(Boolean)
		assert(r_ok)
		return Object{variant = Boolean{l_bool.value == r_bool.value}}
	case operator == InfixOp.NOT_EQ:
		l_bool, l_ok := left.variant.(Boolean)
		assert(l_ok)
		r_bool, r_ok := right.variant.(Boolean)
		assert(r_ok)
		return Object{variant = Boolean{l_bool.value != r_bool.value}}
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
	} else {
		return new_error("identifier not found: {}", id.value)
	}

}
