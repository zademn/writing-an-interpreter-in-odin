package main

import "core:fmt"
import "core:strings"
Lexer :: struct {
	input:         string,
	position:      int, // current position in input (points to current char)
	read_position: int, // current reading position in input (after current char)
	ch:            byte, // current char under examination
}

new_lexer :: proc(input: string) -> Lexer {
	lexer := Lexer{input, 0, 0, 0}
	read_char(&lexer)
	return lexer
}

read_char :: proc(lexer: ^Lexer) {
	if lexer.read_position >= len(lexer.input) {
		lexer.ch = 0 // ASCII NUL char
	} else {
		lexer.ch = lexer.input[lexer.read_position]
	}
	lexer.position = lexer.read_position
	lexer.read_position += 1
}

peek_char :: proc(lexer: ^Lexer) -> byte {
	if lexer.read_position >= len(lexer.input) {
		return 0
	} else {
		return lexer.input[lexer.read_position]
	}
}

is_letter :: proc(c: u8) -> bool {
	return 'a' <= c && c <= 'z' || 'A' <= c && c <= 'Z' || c == '_'
}

read_identifier :: proc(lexer: ^Lexer) -> string {
	pos := lexer.position
	for is_letter(lexer.ch) do read_char(lexer)
	return lexer.input[pos:lexer.position]
}

is_whitespace :: proc(c: u8) -> bool {
	return c == ' ' || c == '\t' || c == '\n' || c == '\r'
}

is_number :: proc(c: u8) -> bool {
	return '0' <= c && c <= '9'
}

read_number :: proc(lexer: ^Lexer) -> string {
	pos := lexer.position
	for is_number(lexer.ch) do read_char(lexer)
	return lexer.input[pos:lexer.position]
}

read_string :: proc(lexer: ^Lexer) -> string {
	pos := lexer.position + 1 // skip "
	for {
		read_char(lexer)
		if lexer.ch == '"' || lexer.ch == 0 {
			break
		}
	}
	return lexer.input[pos:lexer.position]
}
lexer_next_token :: proc(lexer: ^Lexer) -> Token {
	tok: Token
	// skip whitespace
	for is_whitespace(lexer.ch) do read_char(lexer)

	switch c := lexer.ch; c {
	case '=':
		if peek_char(lexer) == '=' {
			read_char(lexer) // consume the second '='
			tok = Token {
				type    = EQ,
				literal = "==",
			}
		} else {
			// Updated to use slice
			tok = Token {
				type    = ASSIGN,
				literal = lexer.input[lexer.position:][:1],
			}
		}
	case ';':
		tok = Token {
			type    = SEMICOLON,
			literal = lexer.input[lexer.position:][:1],
		}
	case '(':
		tok = Token {
			type    = LPAREN,
			literal = lexer.input[lexer.position:][:1],
		}
	case ')':
		// Updated to use slice
		tok = Token {
			type    = RPAREN,
			literal = lexer.input[lexer.position:][:1],
		}
	case ',':
		// Updated to use slice
		tok = Token {
			type    = COMMA,
			literal = lexer.input[lexer.position:][:1],
		}
	case '+':
		// Updated to use slice
		tok = Token {
			type    = PLUS,
			literal = lexer.input[lexer.position:][:1],
		}
	case '-':
		// Updated to use slice
		tok = Token {
			type    = MINUS,
			literal = lexer.input[lexer.position:][:1],
		}
	case '!':
		if peek_char(lexer) == '=' {
			read_char(lexer) // consume the second '='
			tok = Token {
				type    = NOT_EQ,
				literal = "!=",
			}
		} else {
			// Updated to use slice
			tok = Token {
				type    = BANG,
				literal = lexer.input[lexer.position:][:1],
			}
		}
	case '/':
		// Updated to use slice
		tok = Token {
			type    = SLASH,
			literal = lexer.input[lexer.position:][:1],
		}
	case '*':
		// Updated to use slice
		tok = Token {
			type    = ASTERISK,
			literal = lexer.input[lexer.position:][:1],
		}
	case '<':
		// Updated to use slice
		tok = Token {
			type    = LT,
			literal = lexer.input[lexer.position:][:1],
		}
	case '>':
		// Updated to use slice
		tok = Token {
			type    = GT,
			literal = lexer.input[lexer.position:][:1],
		}
	case '{':
		// Updated to use slice
		tok = Token {
			type    = LBRACE,
			literal = lexer.input[lexer.position:][:1],
		}
	case '}':
		// Updated to use slice
		tok = Token {
			type    = RBRACE,
			literal = lexer.input[lexer.position:][:1],
		}
	case '[':
		tok = Token {
			type    = LBRACKET,
			literal = lexer.input[lexer.position:][:1],
		}
	case ']':
		tok = Token {
			type    = RBRACKET,
			literal = lexer.input[lexer.position:][:1],
		}
	case '"':
		tok = Token {
			type    = STRING,
			literal = read_string(lexer),
		}
	case ':':
		tok = Token {
			type    = COLON,
			literal = lexer.input[lexer.position:][:1],
		}
	case 0:
		tok = Token {
			type    = EOF,
			literal = "",
		}
	case:
		if is_letter(c) {
			// read_identifier calls read_char, we gotta exit early to not call it one more time by mistake
			tok.literal = read_identifier(lexer)
			tok.type = lookup_identifier(tok.literal)
			return tok
		} else if is_number(c) {
			tok.type = INT
			tok.literal = read_number(lexer)
			return tok
		} else {
			// Updated to use slice
			tok = Token {
				type    = ILLEGAL,
				literal = lexer.input[lexer.position:][:1],
			}
		}
	}
	read_char(lexer = lexer)
	return tok
}
