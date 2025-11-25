package main

import "core:fmt"
import "core:log"
import "core:strconv"


// # Error messages
EXPECTED_TOKEN_ERROR :: "Expected next token to be `{}`, found `{}` instead"
CONVERSION_ERROR :: "Could not parse {} as {}"
PARSER_FUNCTION_NOT_FOUND :: "No {} parse function for {} found"

// # Expression precedences

// Order matters here, CALL is more important than PREFIX, PRODUCT is more important than SUM etc.
Precedence :: enum {
	LOWEST,
	EQUALS, // ==
	LESSGREATER, // > or <
	SUM, // +
	PRODUCT, // *
	PREFIX, // -X or !X
	CALL, // myFunction(X)
	INDEX,
}

token_precedence :: proc(parser: ^Parser, token_type: TokenType) -> Precedence {
	switch token_type {
	case EQ, NOT_EQ:
		return Precedence.EQUALS
	case LT, GT:
		return Precedence.LESSGREATER
	case PLUS, MINUS:
		return Precedence.SUM
	case SLASH, ASTERISK:
		return Precedence.PRODUCT
	case LPAREN:
		return Precedence.CALL
	case LBRACKET:
		return Precedence.INDEX
	case:
		return Precedence.LOWEST
	}
}
// # Types and Parser
PrefixParseFn :: #type proc(parser: ^Parser) -> Expression
InfixParseFn :: #type proc(parser: ^Parser, left_expr: ^Expression) -> Expression

Parser :: struct {
	lexer:            ^Lexer,
	current_token:    Token,
	peek_token:       Token,
	errors:           [dynamic]string,
	prefix_parse_fns: map[TokenType]PrefixParseFn,
	infix_parse_fns:  map[TokenType]InfixParseFn,
}

// Functions
new_parser :: proc(lexer: ^Lexer) -> Parser {
	parser := Parser {
		lexer = lexer,
	}
	parser.prefix_parse_fns[IDENT] = parse_identifier
	parser.prefix_parse_fns[INT] = parse_integer_literal
	parser.prefix_parse_fns[BANG] = parse_prefix_expression
	parser.prefix_parse_fns[MINUS] = parse_prefix_expression
	parser.prefix_parse_fns[TRUE_T] = parse_boolean
	parser.prefix_parse_fns[FALSE_T] = parse_boolean
	parser.prefix_parse_fns[LPAREN] = parse_grouped_expression
	parser.prefix_parse_fns[IF] = parse_if_expression
	parser.prefix_parse_fns[FUNCTION] = parse_fn_literal
	parser.prefix_parse_fns[STRING] = parse_string_literal
	parser.prefix_parse_fns[LBRACKET] = parse_array_literal
	parser.prefix_parse_fns[LBRACE] = parse_hash_literal

	infix_keys := []TokenType{PLUS, MINUS, SLASH, ASTERISK, EQ, NOT_EQ, LT, GT}
	for k in infix_keys do parser.infix_parse_fns[k] = parse_infix_expression
	parser.infix_parse_fns[LPAREN] = parse_call_expression
	parser.infix_parse_fns[LBRACKET] = parse_index_expression

	parser_next_token(&parser)
	parser_next_token(&parser)
	return parser
}

delete_parser :: proc(parser: ^Parser) {
	delete(parser.errors)
	delete(parser.prefix_parse_fns)
	delete(parser.infix_parse_fns)
}

parser_next_token :: proc(parser: ^Parser) {
	parser.current_token = parser.peek_token
	parser.peek_token = lexer_next_token(parser.lexer)
}

expected_peek :: proc(parser: ^Parser, type: TokenType) -> (msg: string, ok: bool) {
	if parser.peek_token.type != type {
		msg := fmt.tprintf(EXPECTED_TOKEN_ERROR, type, parser.peek_token.type)
		append_elem(&parser.errors, msg)
		log.error(msg)
		return msg, false
	}
	return "", true
}

// ## Expression parsing

parse_boolean :: proc(parser: ^Parser) -> Expression {
	return Expression {
		BooleanLiteral{token = parser.current_token, value = parser.current_token.type == TRUE_T},
	}
}

parse_integer_literal :: proc(parser: ^Parser) -> Expression {
	value, ok := strconv.parse_int(parser.current_token.literal)
	if !ok {
		msg := fmt.tprintf(CONVERSION_ERROR, parser.current_token.literal, "integer")
		append(&parser.errors, msg)
		log.error(msg)
		return Expression{ErrorExpr{message = msg}}
	}
	return Expression{variant = IntegerLiteral{token = parser.current_token, value = value}}
}

parse_identifier :: proc(parser: ^Parser) -> Expression {
	return Expression {
		Identifier{token = parser.current_token, value = parser.current_token.literal},
	}
}
parse_prefix_expression :: proc(parser: ^Parser) -> Expression {
	expr := PrefixExpression {
		token    = parser.current_token,
		operator = PrefixOp.BANG if parser.current_token.literal == "!" else PrefixOp.MINUS,
	}
	parser_next_token(parser)
	expr.right = new_clone(parse_expression(parser, Precedence.PREFIX))
	return Expression{variant = expr}
}

parse_infix_expression :: proc(parser: ^Parser, left_expr: ^Expression) -> Expression {
	expr := InfixExpression {
		token    = parser.current_token,
		left     = new_clone(left_expr^),
		operator = infix_op(parser.current_token.literal),
	}
	prec := token_precedence(parser, parser.current_token.type)
	parser_next_token(parser)
	expr.right = new_clone(parse_expression(parser, prec))
	return Expression{expr}
}

parse_grouped_expression :: proc(parser: ^Parser) -> Expression {
	parser_next_token(parser)
	expr := parse_expression(parser, Precedence.LOWEST)
	if parser.peek_token.type != RPAREN {
		msg := fmt.tprintf(EXPECTED_TOKEN_ERROR, ")", parser.peek_token.literal)
		append(&parser.errors, msg)
		log.error(msg)
		return Expression{ErrorExpr{message = msg}}
	}
	parser_next_token(parser)
	return expr
}

parse_if_expression :: proc(parser: ^Parser) -> Expression {
	// IF (CONDITION) { EXPRESSION } ELSE { EXPRESSION }
	assert(parser.current_token.type == IF)
	expr := IfExpression {
		token = parser.current_token,
	}
	if msg, ok := expected_peek(parser, LPAREN); !ok do return Expression{ErrorExpr{msg}}
	// Eat if and (
	parser_next_token(parser)
	parser_next_token(parser)
	expr.condition = new_clone(parse_expression(parser, Precedence.LOWEST))

	if msg, ok := expected_peek(parser, RPAREN); !ok {
		return Expression{ErrorExpr{message = msg}}
	}
	// Eat )
	parser_next_token(parser)

	if msg, ok := expected_peek(parser, LBRACE); !ok do return Expression{ErrorExpr{msg}}
	// Eat {
	parser_next_token(parser)

	expr.consequence = new_clone(parse_block_statement(parser))

	if parser.peek_token.type == ELSE {
		// Eat else
		parser_next_token(parser)
		if msg, ok := expected_peek(parser, LBRACE); !ok do return Expression{ErrorExpr{msg}}
		// Eat {
		parser_next_token(parser)

		expr.alternative = new_clone(parse_block_statement(parser))
	}
	return Expression{expr}
}

parse_fn_params :: proc(parser: ^Parser) -> (identifiers: [dynamic]^Identifier, err: string) {
	// (identifier, identifier, ...)
	assert(parser.current_token.type == LPAREN)

	if parser.peek_token.type == RPAREN {
		// Eat closing )
		parser_next_token(parser)
		return identifiers, ""
	}

	// Eat first identifier.
	parser_next_token(parser)
	ident := Identifier {
		token = parser.current_token,
		value = parser.current_token.literal,
	}
	append_elem(&identifiers, new_clone(ident))
	for parser.peek_token.type == COMMA {
		// Eat COMMA
		parser_next_token(parser)
		// Eat next identifier
		parser_next_token(parser)
		ident := Identifier {
			token = parser.current_token,
			value = parser.current_token.literal,
		}
		append_elem(&identifiers, new_clone(ident))
	}
	if msg, ok := expected_peek(parser, RPAREN); !ok do return identifiers, msg
	// Eat closing )
	parser_next_token(parser)

	return identifiers, ""

}
parse_fn_literal :: proc(parser: ^Parser) -> Expression {
	assert(parser.current_token.type == FUNCTION)
	lit := FunctionLiteral {
		token = parser.current_token,
	}

	if msg, ok := expected_peek(parser, LPAREN); !ok {
		return Expression{ErrorExpr{msg}}
	}
	// Eat (
	parser_next_token(parser)

	parameters, err := parse_fn_params(parser)
	if err != "" do return Expression{ErrorExpr{err}}
	lit.parameters = parameters
	if msg, ok := expected_peek(parser, LBRACE); !ok do return Expression{ErrorExpr{msg}}
	// Eat {
	parser_next_token(parser)
	lit.body = new_clone(parse_block_statement(parser))
	return Expression{lit}
}

parse_expression_list :: proc(
	parser: ^Parser,
	end: TokenType,
) -> (
	list: [dynamic]^Expression,
	err: string,
) {
	if parser.peek_token.type == end {
		// Eat end token when no args
		parser_next_token(parser)
		return list, ""
	}
	// Eat first elem
	parser_next_token(parser)
	append_elem(&list, new_clone(parse_expression(parser, Precedence.LOWEST)))

	for parser.peek_token.type == COMMA {
		// Eat comma and next arg
		parser_next_token(parser)
		parser_next_token(parser)
		append_elem(&list, new_clone(parse_expression(parser, Precedence.LOWEST)))
	}
	if msg, ok := expected_peek(parser, end); !ok do return list, msg
	// Eat end token
	parser_next_token(parser)
	return list, ""
}

parse_call_expression :: proc(parser: ^Parser, fn: ^Expression) -> Expression {
	assert(parser.current_token.type == LPAREN)
	expr := CallExpression {
		token = parser.current_token,
		fn    = new_clone(fn^),
	}
	args, err := parse_expression_list(parser, RPAREN)
	expr.args = args
	if err != "" do return Expression{ErrorExpr{err}}
	return Expression{expr}
}


parse_array_literal :: proc(parser: ^Parser) -> Expression {
	assert(parser.current_token.type == LBRACKET)
	array := ArrayLiteral {
		token = parser.current_token,
	}
	elements, err := parse_expression_list(parser, RBRACKET)
	array.elements = elements
	if err != "" do return Expression{ErrorExpr{err}}
	return Expression{array}
}


parse_string_literal :: proc(parser: ^Parser) -> Expression {
	return Expression {
		StringLiteral{token = parser.current_token, value = parser.current_token.literal},
	}
}

parse_hash_literal :: proc(parser: ^Parser) -> Expression {
	h := HashLiteral {
		token = parser.current_token,
	}

	for parser.peek_token.type != RBRACE {
		// Eat key
		parser_next_token(parser)
		key := parse_expression(parser, Precedence.LOWEST)
		if parser.peek_token.type != COLON {
			return Expression{ErrorExpr{"no colon"}}
		}
		if msg, ok := expected_peek(parser, COLON); !ok do return Expression{ErrorExpr{msg}}
		// Eat colon
		parser_next_token(parser)
		// Eat value
		parser_next_token(parser)
		value := parse_expression(parser, Precedence.LOWEST)
		append(&h.keys, key)
		append(&h.values, value)
		// h.pairs[to_string(&key)] = value
		if parser.peek_token.type != RBRACE {
			if msg, ok := expected_peek(parser, COMMA); !ok do return Expression{ErrorExpr{msg}}
			// Eat comma
			parser_next_token(parser)
		}
	}

	// Eat }
	parser_next_token(parser)

	return Expression{h}
}

parse_index_expression :: proc(parser: ^Parser, left: ^Expression) -> Expression {
	exp := IndexExpression {
		token = parser.current_token,
		left  = new_clone(left^),
	}
	// parse [
	parser_next_token(parser)
	exp.index = new_clone(parse_expression(parser, Precedence.LOWEST))
	if msg, ok := expected_peek(parser, RBRACKET); !ok do return Expression{ErrorExpr{msg}}
	parser_next_token(parser)
	return Expression{exp}

}
parse_expression :: proc(parser: ^Parser, precedence: Precedence) -> Expression {
	// Section 2.7 for how this works.
	prefix := parser.prefix_parse_fns[parser.current_token.type]
	if prefix == nil {
		msg := fmt.tprintf(PARSER_FUNCTION_NOT_FOUND, "prefix", parser.current_token.type)
		append_elem(&parser.errors, msg)
		log.error(msg)
		return Expression{ErrorExpr{message = msg}}
	}
	left_expr := prefix(parser)
	for parser.peek_token.type != SEMICOLON &&
	    precedence < token_precedence(parser, parser.peek_token.type) {
		infix := parser.infix_parse_fns[parser.peek_token.type]
		if infix == nil {
			log.errorf(PARSER_FUNCTION_NOT_FOUND, "infix", parser.current_token.type)
			return left_expr
		}
		parser_next_token(parser)
		left_expr = infix(parser, &left_expr)
	}
	return left_expr
}

// ## Statement parsing

parse_let_statement :: proc(parser: ^Parser) -> (stmt: LetStatement, err: bool) {
	// LET IDENT ASSIGN EXPRESSION SEMICOLON
	assert(parser.current_token.type == LET)
	stmt = LetStatement {
		token = parser.current_token,
	}
	if msg, ok := expected_peek(parser, IDENT); !ok do return LetStatement{}, true

	// Eat IDENT
	parser_next_token(parser)
	stmt.name = Identifier {
		token = parser.current_token,
		value = parser.current_token.literal,
	}

	if msg, ok := expected_peek(parser, ASSIGN); !ok do return LetStatement{}, true

	// Eat =
	parser_next_token(parser)
	// Eat EXPRESSION
	parser_next_token(parser)

	stmt.value = parse_expression(parser, Precedence.LOWEST)
	if parser.peek_token.type == SEMICOLON do parser_next_token(parser)
	// Skip experssion until we encounter semicolon for now.
	// for parser.current_token.type != SEMICOLON do parser_next_token(parser)
	return stmt, false
}

parse_return_statement :: proc(parser: ^Parser) -> (stmt: ReturnStatement, err: bool) {
	// RETURN EXPRESSION
	stmt = ReturnStatement {
		token = parser.current_token,
	}
	parser_next_token(parser)
	// Skip expression until we learn how to handle them
	stmt.return_value = parse_expression(parser, Precedence.LOWEST)
	if parser.peek_token.type == SEMICOLON do parser_next_token(parser)
	// for parser.current_token.type != SEMICOLON do parser_next_token(parser)
	return stmt, false
}

parse_expression_statement :: proc(parser: ^Parser) -> (stmt: ExpressionStatement, err: bool) {
	stmt = ExpressionStatement {
		token      = parser.current_token,
		expression = parse_expression(parser, Precedence.LOWEST),
	}
	// Semicolons are optional
	if parser.peek_token.type == SEMICOLON do parser_next_token(parser)
	return stmt, false
}
parse_statement :: proc(parser: ^Parser) -> (stmt: Statement, err: bool) {
	switch parser.current_token.type {
	case LET:
		let_stmt, err := parse_let_statement(parser)
		return Statement{let_stmt}, err
	case RETURN:
		ret_stmt, err := parse_return_statement(parser)
		return Statement{ret_stmt}, err
	case:
		exp_stmt, err := parse_expression_statement(parser)
		return Statement{exp_stmt}, err
	}
}

parse_block_statement :: proc(parser: ^Parser) -> BlockStatement {
	assert(parser.current_token.type == LBRACE)
	block := BlockStatement {
		token = parser.current_token,
	}
	parser_next_token(parser)
	for parser.current_token.type != RBRACE && parser.current_token.type != EOF {
		stmt, err := parse_statement(parser)
		if !err {
			append(&block.statements, stmt)
		}
		parser_next_token(parser)
	}
	return block
}

// ## Program parsing
parse_program :: proc(parser: ^Parser) -> Program {
	program := Program {
		statements = [dynamic]Statement{},
	}

	for parser.current_token.type != EOF {
		stmt, err := parse_statement(parser)
		if !err {
			append(&program.statements, stmt)
		}
		parser_next_token(parser)
	}
	return program
}
