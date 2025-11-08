package main

import "core:fmt"

EXPECTED_TOKEN_ERROR :: "Expected next token to be `{}`, found `{}` instead"
Parser :: struct {
	lexer:         ^Lexer,
	current_token: Token,
	peek_token:    Token,
	errors:        [dynamic]string,
}

new_parser :: proc(lexer: ^Lexer) -> Parser {
	parser := Parser {
		lexer = lexer,
	}
	parser_next_token(&parser)
	parser_next_token(&parser)
	return parser
}

parser_next_token :: proc(parser: ^Parser) {
	parser.current_token = parser.peek_token
	parser.peek_token = lexer_next_token(parser.lexer)
}

parse_let_statement :: proc(parser: ^Parser) -> (stmt: LetStatement, err: bool) {
	// LET IDENT ASSIGN EXPRESSION SEMICOLON
	assert(parser.current_token.type == LET)
	stmt = LetStatement {
		token = parser.current_token,
	}

	if parser.peek_token.type != IDENT {
		msg := fmt.tprintf(EXPECTED_TOKEN_ERROR, IDENT, parser.peek_token.type)
		append(&parser.errors, msg)
		fmt.eprintln(msg)
		return LetStatement{}, true
	}
	parser_next_token(parser)
	stmt.name = Identifier {
		token = parser.current_token,
		value = parser.current_token.literal,
	}
	if parser.peek_token.type != ASSIGN {
		msg := fmt.tprintf(EXPECTED_TOKEN_ERROR, ASSIGN, parser.peek_token.type)
		append(&parser.errors, msg)
		fmt.eprintln(msg)
		return LetStatement{}, true
	}
	parser_next_token(parser)

	// Skip experssion until we encounter semicolon for now.
	for parser.current_token.type != SEMICOLON do parser_next_token(parser)
	return stmt, false
}

parse_return_statement :: proc(parser: ^Parser) -> (stmt: ReturnStatement, err: bool) {
	// RETURN EXPRESSION 
	stmt = ReturnStatement {
		token = parser.current_token,
	}
	parser_next_token(parser)
	// Skip expression until we learn how to handle them
	for parser.current_token.type != SEMICOLON do parser_next_token(parser)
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
		return Statement{}, true
	}
}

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
