package main

import "core:fmt"
import "core:strings"
Lexer :: struct{
    input: string,
    position: int, // current position in input (points to current char)
    read_position: int, // current reading position in input (after current char)
    ch: byte // current char under rxamination
}

new_lexer::proc(input: string) -> Lexer{
    lexer := Lexer{input, 0, 0, 0}
    read_char(&lexer)
    return lexer
}

read_char ::proc (lexer: ^Lexer){
    if lexer.read_position >= len(lexer.input){
        lexer.ch = 0 // ASCII NUL char 
    } else{
        lexer.ch = lexer.input[lexer.read_position]
    }
    lexer.position = lexer.read_position
    lexer.read_position+=1
}

token_from_u8 :: proc(token_type: TokenType, c: u8) -> Token{
    t: []u8 = {c}
    return Token{type = token_type, literal = strings.clone(string(t))}
}

is_letter::proc(c: u8) -> bool{
    return 'a' <= c && c <= 'z' || 'A' <= c && c<= 'Z' || c == '_' 
}

read_identifier :: proc(lexer: ^Lexer) -> string{
    pos := lexer.position
    for is_letter(lexer.ch) do read_char(lexer)
    return lexer.input[pos:lexer.position]
}

is_whitespace:: proc(c: u8) -> bool{
    return c == ' ' || c == '\t' || c == '\n' || c == '\r'
}

skip_whitespace ::proc(lexer: ^Lexer){
    for is_whitespace(lexer.ch) do read_char(lexer)
}

is_number::proc(c: u8) -> bool{
    return '0' <= c && c <= '9'
}

read_number :: proc(lexer: ^Lexer) -> string{
    pos:= lexer.position
    for is_number(lexer.ch) do read_char(lexer)
    return lexer.input[pos:lexer.position]
}

next_token :: proc(lexer: ^Lexer) -> Token {
    tok: Token
    skip_whitespace(lexer)
    switch c: = lexer.ch; c{
        case '=':
            tok = token_from_u8(ASSIGN, c)
        case ';':
            tok = token_from_u8(SEMICOLON, c)
        case '(':
            tok = token_from_u8(LPAREN, c)
        case ')':
            tok = token_from_u8(RPAREN, c)
        case ',':
            tok = token_from_u8(COMMA, c)
        case '+':
            tok = token_from_u8(PLUS, c)
        case '{':
            tok = token_from_u8(LBRACE, c)
        case '}':
            tok = token_from_u8(RBRACE, c)
        case 0:
            tok = Token{type = EOF, literal = ""}
        case:
            if is_letter(c){
                // read_identifier calls read_char, we gotta exit early to not call it one more time by mistake
                tok.literal = read_identifier(lexer)
                tok.type = lookup_identifier(tok.literal)
                return tok
            } else if is_number(c){
                tok.type = INT
                tok.literal = read_number(lexer)
                return tok
            } else{
                tok = token_from_u8(ILLEGAL, c)
            }
    }
    read_char(lexer=lexer)  
    return tok
}
