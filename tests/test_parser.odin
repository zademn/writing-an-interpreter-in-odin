package tests

import m ".."
import "core:fmt"
import "core:os"
import "core:testing"

@(test)
test_parser :: proc(t: ^testing.T) {
	data, ok := os.read_entire_file("tests/parser_example.monkey")
	defer delete(data)
	if !ok {
		fmt.eprintln("Error reading file")
		assert(false, "Failed to read test file")
	}
	content := string(data)
	lexer := m.new_lexer(input = content)
	parser := m.new_parser(&lexer)
	defer delete(parser.errors)
	program := m.parse_program(&parser)
	defer delete(program.statements)

	expected_statements := []m.Statement {
		m.Statement {
			variant = m.LetStatement {
				token = m.Token{type = "LET", literal = "let"},
				name = m.Identifier{token = m.Token{type = "IDENT", literal = "x"}, value = "x"},
				value = m.Expression{},
			},
		},
		m.Statement {
			variant = m.LetStatement {
				token = m.Token{type = "LET", literal = "let"},
				name = m.Identifier{token = m.Token{type = "IDENT", literal = "y"}, value = "y"},
				value = m.Expression{},
			},
		},
		m.Statement {
			variant = m.LetStatement {
				token = m.Token{type = "LET", literal = "let"},
				name = m.Identifier {
					token = m.Token{type = "IDENT", literal = "foobar"},
					value = "foobar",
				},
				value = m.Expression{},
			},
		},
		m.Statement {
			variant = m.ReturnStatement {
				token = m.Token{type = m.RETURN, literal = "return"},
				return_value = m.Expression{},
			},
		},
		m.Statement {
			variant = m.ReturnStatement {
				token = m.Token{type = m.RETURN, literal = "return"},
				return_value = m.Expression{},
			},
		},
	}

	// fmt.println(program.statements)
	// fmt.println(len(program.statements))
	fmt.printfln("parser errors: {}", len(parser.errors))
	assert(
		len(program.statements) == len(expected_statements),
		"Program doesn't contain 3 statements",
	)
	for e_stmt, i in expected_statements {
		assert(e_stmt == program.statements[i])
	}
	expected_err := fmt.tprintf(m.EXPECTED_TOKEN_ERROR, m.ASSIGN, m.PLUS)
	assert(parser.errors[0] == expected_err)
}
