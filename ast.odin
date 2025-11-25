package main

import "core:fmt"
import "core:strings"

// ## Expressions
Expression :: struct {
	variant: union {
		BooleanLiteral,
		Identifier,
		IntegerLiteral,
		StringLiteral,
		ArrayLiteral,
		HashLiteral,
		IndexExpression,
		PrefixExpression,
		InfixExpression,
		IfExpression,
		FunctionLiteral,
		CallExpression,
		ErrorExpr,
	},
}

expression_to_string :: proc(expr: ^Expression) -> string {
	switch &v in expr.variant {
	case Identifier:
		return to_string(&v)
	case IntegerLiteral:
		return to_string(&v)
	case PrefixExpression:
		return to_string(&v)
	case InfixExpression:
		return to_string(&v)
	case BooleanLiteral:
		return to_string(&v)
	case IfExpression:
		return to_string(&v)
	case FunctionLiteral:
		return to_string(&v)
	case ErrorExpr:
		return to_string(&v)
	case CallExpression:
		return to_string(&v)
	case StringLiteral:
		return to_string(&v)
	case ArrayLiteral:
		return to_string(&v)
	case IndexExpression:
		return to_string(&v)
	case HashLiteral:
		return to_string(&v)
	case:
		return ""
	}
	return ""
}

ErrorExpr :: struct {
	message: string,
}
error_to_string :: proc(e: ^ErrorExpr) -> string {
	return e.message
}
BooleanLiteral :: struct {
	token: Token,
	value: bool,
}

boolean_to_string :: proc(b: ^BooleanLiteral) -> string {
	return b.token.literal
}

Identifier :: struct {
	token: Token,
	value: string,
}

identifier_to_string :: proc(id: ^Identifier) -> string {
	return id.value
}

IntegerLiteral :: struct {
	token: Token,
	value: int,
}

integer_literal_to_string :: proc(il: ^IntegerLiteral) -> string {
	return il.token.literal
}


FunctionLiteral :: struct {
	token:      Token,
	parameters: [dynamic]^Identifier,
	body:       ^BlockStatement,
}

function_literal_to_string :: proc(expr: ^FunctionLiteral) -> string {
	params := [dynamic]string{}
	defer delete(params)
	for &p in expr.parameters {
		append_elem(&params, to_string(p))
	}
	s := strings.join(params[:], ", ")
	defer delete(s)
	body := to_string(expr.body)
	defer delete(body)
	return fmt.tprintf("{} ({}), {}", expr.token.literal, s, body)
}

CallExpression :: struct {
	token: Token, // The { token
	fn:    ^Expression, // Identifier or function Literal.
	args:  [dynamic]^Expression,
}

call_expression_to_string :: proc(expr: ^CallExpression) -> string {
	// buf: []u8
	args := [dynamic]string{}
	defer delete(args)
	for arg in expr.args {
		append_elem(&args, to_string(arg))
	}
	s := strings.join(args[:], ", ")
	defer delete(s)
	fn_s := to_string(expr.fn)
	return fmt.tprintf("{}({})", fn_s, s)
}
PrefixOp :: enum {
	MINUS,
	BANG,
}

prefix_op_to_string :: proc(op: PrefixOp) -> string {
	using PrefixOp
	switch op {
	case MINUS:
		return "-"
	case BANG:
		return "!"
	case:
		return ""
	}
}

PrefixExpression :: struct {
	token:    Token, // Prefix token, "!", "-"
	operator: PrefixOp,
	right:    ^Expression, // We make this a pointer because of cycle definitions
}

prefix_expression_to_string :: proc(expr: ^PrefixExpression) -> string {
	return fmt.tprintf("({}{})", to_string(expr.operator), to_string(expr.right))
}

InfixOp :: enum {
	PLUS,
	MINUS,
	PRODUCT,
	DIVIDE,
	GT,
	LT,
	EQ,
	NOT_EQ,
	ERR,
}
Infix_Op_Str :: [InfixOp]string {
	.PLUS    = "+",
	.MINUS   = "-",
	.PRODUCT = "*",
	.DIVIDE  = "/",
	.GT      = ">",
	.LT      = "<",
	.EQ      = "==",
	.NOT_EQ  = "!=",
	.ERR     = "ERR",
}

infix_op_to_string :: proc(op: InfixOp) -> string {
	d := Infix_Op_Str
	return d[op]
}
infix_op :: proc(s: string) -> InfixOp {
	using InfixOp
	switch s {
	case "+":
		return PLUS
	case "-":
		return MINUS
	case "*":
		return PRODUCT
	case "/":
		return DIVIDE
	case ">":
		return GT
	case "<":
		return LT
	case "==":
		return EQ
	case "!=":
		return NOT_EQ
	case:
		return ERR
	}
}

InfixExpression :: struct {
	token:    Token,
	left:     ^Expression,
	right:    ^Expression,
	operator: InfixOp,
}


infix_expression_to_string :: proc(expr: ^InfixExpression) -> string {
	return fmt.tprintf(
		"({} {} {})",
		to_string(expr.left),
		to_string(expr.operator),
		to_string(expr.right),
	)
}

IfExpression :: struct {
	token:       Token,
	condition:   ^Expression,
	consequence: ^BlockStatement,
	alternative: ^BlockStatement,
}

if_expression_to_string :: proc(expr: ^IfExpression) -> string {
	// TODO: Make else optional
	sc := to_string(expr.consequence)
	defer delete(sc)
	if expr.alternative != nil {
		sa := to_string(expr.alternative)
		defer delete(sa)
		return fmt.tprintf("if {} {} else {}", to_string(expr.condition), sc, sa)
	}
	return fmt.tprintf("if {} {}", to_string(expr.condition), sc)
}

StringLiteral :: struct {
	token: Token,
	value: string,
}

string_litral_to_string :: proc(expr: ^StringLiteral) -> string {
	return expr.value
}

ArrayLiteral :: struct {
	token:    Token,
	elements: [dynamic]^Expression,
}

array_literal_to_string :: proc(expr: ^ArrayLiteral) -> string {
	elements := [dynamic]string{}
	defer delete(elements)
	for p in expr.elements {
		append_elem(&elements, to_string(p))
	}
	s := strings.join(elements[:], ", ")
	defer delete(s)
	return fmt.tprintf("[{}]", s)

}

HashLiteral :: struct {
	token:  Token,
	keys:   [dynamic]Expression,
	values: [dynamic]Expression,
	// pairs: map[string]Expression,
}

hash_literal_to_string :: proc(expr: ^HashLiteral) -> string {
	pairs := [dynamic]string{}
	defer delete(pairs)
	// for k, &v in expr.pairs {
	// 	v_s := to_string(&v)
	// 	defer delete(v_s)
	// 	append_elem(&pairs, fmt.tprintf("{}:{}", k, v_s))
	// }
	for &k, i in expr.keys {
		v_s := to_string(&expr.values[i])
		defer delete(v_s)
		append_elem(&pairs, fmt.tprintf("{}:{}", to_string(&k), v_s))
	}
	s := strings.join(pairs[:], ", ")
	defer delete(s)
	return fmt.tprintf("{{}}", s)
}

IndexExpression :: struct {
	token: Token,
	left:  ^Expression,
	index: ^Expression,
}

index_expression_to_string :: proc(expr: ^IndexExpression) -> string {
	return fmt.tprintf("({}[{}])", to_string(expr.left), to_string(expr.index))
}
// ## Statements

Statement :: struct {
	variant: union {
		LetStatement,
		ReturnStatement,
		ExpressionStatement,
	},
}

statement_to_string :: proc(stmt: ^Statement) -> string {
	switch &v in stmt.variant {
	case LetStatement:
		return to_string(&v)
	case ReturnStatement:
		return to_string(&v)
	case ExpressionStatement:
		return to_string(&v)
	case:
		return ""
	}
}

LetStatement :: struct {
	token: Token,
	name:  Identifier,
	value: Expression,
}

let_statement_to_string :: proc(stmt: ^LetStatement) -> string {
	return fmt.tprintf(
		"{} {} = {};",
		stmt.token.literal,
		to_string(&stmt.name),
		to_string(&stmt.value),
	)
}

ReturnStatement :: struct {
	token:        Token,
	return_value: Expression,
}
return_statement_to_string :: proc(stmt: ^ReturnStatement) -> string {
	return fmt.tprintf("{} {};", stmt.token.literal, to_string(&stmt.return_value))
}

ExpressionStatement :: struct {
	token:      Token, // First token of the expression
	expression: Expression,
}

expression_statement_to_string :: proc(stmt: ^ExpressionStatement) -> string {
	return to_string(&stmt.expression)
}

BlockStatement :: struct {
	token:      Token, // { token
	statements: [dynamic]Statement,
}

block_statement_to_string :: proc(stmt: ^BlockStatement) -> string {
	buf: [dynamic]u8
	for &s in stmt.statements {
		append_elem_string(&buf, to_string(&s))}
	return string(buf[:])
}

// ## Program
Program :: struct {
	statements: [dynamic]Statement,
}

program_to_string :: proc(program: ^Program) -> string {
	buf: [dynamic]u8
	for &s in program.statements {
		append_elem_string(&buf, to_string(&s))
	}
	return string(buf[:])
}

// ## Cleanup
delete_expr :: proc(expr: ^Expression) {
	switch e in expr.variant {
	case PrefixExpression:
		delete_expr(e.right)
		free(e.right)
	case InfixExpression:
		delete_expr(e.right)
		delete_expr(e.left)
		free(e.left)
		free(e.right)
	case IfExpression:
		delete_expr(e.condition)
		free(e.condition)
		for &s in e.consequence.statements {
			delete_stmt(&s)
		}
		delete(e.consequence.statements)
		free(e.consequence)
		if e.alternative != nil {
			for &s in e.alternative.statements {
				delete_stmt(&s)
			}
			delete(e.alternative.statements)
			free(e.alternative)
		}
	case FunctionLiteral:
		for &s in e.body.statements {
			delete_stmt(&s)
		}
		delete(e.body.statements)
		free(e.body)
		for id in e.parameters {
			free(id)
		}
		delete(e.parameters)
	case CallExpression:
		for &arg in e.args {
			delete_expr(arg)
			free(arg)
		}
		delete(e.args)
		delete_expr(e.fn)
		free(e.fn)
	case ArrayLiteral:
		for &elem in e.elements {
			delete_expr(elem)
			free(elem)
		}
		delete(e.elements)
	case IndexExpression:
		delete_expr(e.left)
		delete_expr(e.index)
		free(e.index)
		free(e.left)
	case HashLiteral:
		// for _, &v in e.pairs {
		// 	delete_expr(&v)
		// }
		// delete(e.pairs)
		for &k in e.keys do delete_expr(&k)
		for &v in e.values do delete_expr(&v)
		delete(e.keys)
		delete(e.values)
	case Identifier, IntegerLiteral, BooleanLiteral, ErrorExpr, StringLiteral:
	}
}
delete_stmt :: proc(stmt: ^Statement) {
	switch &s in stmt.variant {
	case ExpressionStatement:
		delete_expr(&s.expression)
	case ReturnStatement:
		delete_expr(&s.return_value)
	case LetStatement:
		delete_expr(&s.value)
	}
}
delete_program :: proc(program: ^Program) {
	for &stmt in program.statements {
		delete_stmt(&stmt)
	}
	delete(program.statements)
}


// String functions
to_string :: proc {// Expressions
	expression_to_string,
	boolean_to_string,
	identifier_to_string,
	integer_literal_to_string,
	string_litral_to_string,
	hash_literal_to_string,
	array_literal_to_string,
	infix_op_to_string,
	infix_expression_to_string,
	prefix_op_to_string,
	prefix_expression_to_string,
	if_expression_to_string,
	index_expression_to_string,
	function_literal_to_string,
	call_expression_to_string,
	error_to_string,
	// Statements
	program_to_string,
	statement_to_string,
	let_statement_to_string,
	return_statement_to_string,
	expression_statement_to_string,
	block_statement_to_string,
}


statement_token_literal :: proc(statement: ^Statement) -> string {
	return ""
}
token_literal :: proc(program: ^Program) -> string {
	if len(program.statements) > 0 {
		return statement_token_literal(&program.statements[0])
	} else {
		return ""
	}
}

// ## Node

Node :: struct {
	variant: union {
		Program,
		Statement,
		Expression,
		BlockStatement,
	},
}
