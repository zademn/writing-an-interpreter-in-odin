package main

Statement :: struct {
	variant: union {
		LetStatement,
		ReturnStatement,
	},
}
Expression :: struct {}

Program :: struct {
	statements: [dynamic]Statement,
}

Identifier :: struct {
	token: Token,
	value: string,
}


LetStatement :: struct {
	token: Token,
	name:  Identifier,
	value: Expression,
}

ReturnStatement :: struct {
	token:        Token,
	return_value: Expression,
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
