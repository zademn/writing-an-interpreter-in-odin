package tests

import m ".."
import "core:fmt"
import "core:os"
import "core:testing"

// @(test)

// my_test :: proc(t: ^testing.T) {
// 	n := 2 + 2
// 	testing.expect(t, n == 4, "2+2 failed to be 4")
// }

@(test)
test_lexer :: proc(t: ^testing.T) {
	data, ok := os.read_entire_file("tests/lexer_example.monkey")
	defer delete(data)
	if !ok {
		fmt.eprintln("Error reading file")
		assert(false, "Failed to read test file")
	}
	content := string(data)

	lexer := m.new_lexer(input = content)

	expected_tokens := []m.Token {
		m.Token{m.LET, "let"},
		m.Token{m.IDENT, "five"},
		m.Token{m.ASSIGN, "="},
		m.Token{m.INT, "5"},
		m.Token{m.SEMICOLON, ";"},
		m.Token{m.LET, "let"},
		m.Token{m.IDENT, "add"},
		m.Token{m.ASSIGN, "="},
		m.Token{m.FUNCTION, "fn"},
		m.Token{m.LPAREN, "("},
		m.Token{m.IDENT, "x"},
		m.Token{m.COMMA, ","},
		m.Token{m.IDENT, "y"},
		m.Token{m.RPAREN, ")"},
		m.Token{m.LBRACE, "{"},
		m.Token{m.IDENT, "x"},
		m.Token{m.PLUS, "+"},
		m.Token{m.IDENT, "y"},
		m.Token{m.SEMICOLON, ";"},
		m.Token{m.RBRACE, "}"},
		m.Token{m.SEMICOLON, ";"},
		m.Token{m.LET, "let"},
		m.Token{m.IDENT, "result"},
		m.Token{m.ASSIGN, "="},
		m.Token{m.IDENT, "add"},
		m.Token{m.LPAREN, "("},
		m.Token{m.IDENT, "five"},
		m.Token{m.COMMA, ","},
		m.Token{m.IDENT, "ten"},
		m.Token{m.RPAREN, ")"},
		m.Token{m.SEMICOLON, ";"},
		m.Token{m.BANG, "!"},
		m.Token{m.MINUS, "-"},
		m.Token{m.SLASH, "/"},
		m.Token{m.ASTERISK, "*"},
		m.Token{m.INT, "5"},
		m.Token{m.SEMICOLON, ";"},
		m.Token{m.INT, "5"},
		m.Token{m.LT, "<"},
		m.Token{m.INT, "10"},
		m.Token{m.GT, ">"},
		m.Token{m.INT, "5"},
		m.Token{m.SEMICOLON, ";"},
		m.Token{m.IF, "if"},
		m.Token{m.LPAREN, "("},
		m.Token{m.INT, "5"},
		m.Token{m.LT, "<"},
		m.Token{m.INT, "10"},
		m.Token{m.RPAREN, ")"},
		m.Token{m.LBRACE, "{"},
		m.Token{m.RETURN, "return"},
		m.Token{m.TRUE_T, "true"},
		m.Token{m.SEMICOLON, ";"},
		m.Token{m.RBRACE, "}"},
		m.Token{m.ELSE, "else"},
		m.Token{m.LBRACE, "{"},
		m.Token{m.RETURN, "return"},
		m.Token{m.FALSE_T, "false"},
		m.Token{m.SEMICOLON, ";"},
		m.Token{m.RBRACE, "}"},
		m.Token{m.INT, "10"},
		m.Token{m.EQ, "=="},
		m.Token{m.INT, "10"},
		m.Token{m.SEMICOLON, ";"},
		m.Token{m.INT, "10"},
		m.Token{m.NOT_EQ, "!="},
		m.Token{m.INT, "9"},
		m.Token{m.SEMICOLON, ";"},
		m.Token{m.STRING, "foobar"},
		m.Token{m.STRING, "foo bar"},
		m.Token{m.LBRACKET, "["},
		m.Token{m.INT, "1"},
		m.Token{m.COMMA, ","},
		m.Token{m.INT, "2"},
		m.Token{m.RBRACKET, "]"},
		m.Token{m.SEMICOLON, ";"},
		m.Token{m.LBRACE, "{"},
		m.Token{m.STRING, "foo"},
		m.Token{m.COLON, ":"},
		m.Token{m.STRING, "bar"},
		m.Token{m.RBRACE, "}"},
		m.Token{m.EOF, ""},
	}
	for e_tok in expected_tokens {
		tok := m.lexer_next_token(&lexer)
		testing.expect_value(t, tok, e_tok)
	}
}
