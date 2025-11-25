package main

// Using string because it's easier to debug, practically you would use an int or a byte
TokenType :: distinct string

Token :: struct {
	type:    TokenType,
	literal: string,
}

lookup_identifier :: proc(s: string) -> TokenType {
	switch s {
	case "fn":
		return FUNCTION
	case "let":
		return LET
	case "true":
		return TRUE_T
	case "false":
		return FALSE_T
	case "if":
		return IF
	case "else":
		return ELSE
	case "return":
		return RETURN
	case:
		return IDENT
	}
}


// Identifiers + literals
ILLEGAL :: "ILLEGAL"
EOF :: "EOF"

// Identifiers + literals
IDENT :: "IDENT" // add, foobar, x, y, ...
INT :: "INT" // 1343456
STRING :: "STRING"

// Delimiters
COMMA :: ","
COLON :: ":"
SEMICOLON :: ";"
LPAREN :: "("
RPAREN :: ")"
LBRACE :: "{"
RBRACE :: "}"
LBRACKET :: "["
RBRACKET :: "]"

// Keywords
FUNCTION :: "FUNCTION"
LET :: "LET"
TRUE_T :: "TRUE"
FALSE_T :: "FALSE"
IF :: "IF"
ELSE :: "ELSE"
RETURN :: "RETURN"

// Operators
ASSIGN :: "="
PLUS :: "+"
MINUS :: "-"
BANG :: "!"
ASTERISK :: "*"
SLASH :: "/"
LT :: "<"
GT :: ">"
EQ :: "=="
NOT_EQ :: "!="
