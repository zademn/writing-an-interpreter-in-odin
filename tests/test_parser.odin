#+feature dynamic-literals
package tests

import m ".."
import "core:fmt"
import "core:log"
import "core:os"
import "core:strings"
import "core:testing"

// @(test)
test_simple_parser :: proc(t: ^testing.T) {
	// Read data and parse program
	data, ok := os.read_entire_file("tests/parser_example.monkey")
	defer delete(data)
	if !ok {
		fmt.eprintln("Error reading file")
		assert(false, "Failed to read test file")
	}
	content := string(data)
	lexer := m.new_lexer(input = content)
	parser := m.new_parser(&lexer)
	defer m.delete_parser(&parser)
	program := m.parse_program(&parser)
	defer delete(program.statements)

	// Print program
	s := m.to_string(&program)
	defer delete(s)
	log.debugf("{}", s)
	log.debugf("{}", parser.errors[:])
	// Set expected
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
	testing.expect_value(t, len(program.statements), len(expected_statements))
	for e_stmt, i in expected_statements {
		// TODO: Fix this where clause
		// testing.expect_value(t, program.statements[i], e_stmt)
	}
	expected_err := fmt.tprintf(m.EXPECTED_TOKEN_ERROR, m.ASSIGN, m.PLUS)
	testing.expect_value(t, parser.errors[0], expected_err)
}


@(test)
test_simple_expression :: proc(t: ^testing.T) {
	input := "foo;"
	lexer := m.new_lexer(input)
	parser := m.new_parser(&lexer)
	defer m.delete_parser(&parser)
	program := m.parse_program(&parser)
	defer delete(program.statements)

	testing.expect_value(t, len(program.statements), 1)
	stmt := program.statements[0].variant.(m.ExpressionStatement)
	// testing.expect_value(t, typeid_of(type_of(stmt)), typeid_of(m.ExpressionStatement))
	ident := stmt.expression.variant.(m.Identifier)
	// testing.expect_value(t, typeid_of(type_of(ident)), typeid_of(m.Identifier))
	testing.expect_value(t, ident.token.literal, "foo")
	testing.expect_value(t, ident.value, "foo")
}

@(test)
test_integer_literal_expression :: proc(t: ^testing.T) {
	input := "5;"
	lexer := m.new_lexer(input)
	parser := m.new_parser(&lexer)
	defer m.delete_parser(&parser)
	program := m.parse_program(&parser)
	defer delete(program.statements)

	testing.expect_value(t, len(program.statements), 1)
	stmt := program.statements[0].variant.(m.ExpressionStatement)
	// testing.expect_value(t, typeid_of(type_of(stmt)), typeid_of(m.ExpressionStatement))
	literal := stmt.expression.variant.(m.IntegerLiteral)
	// testing.expect_value(t, typeid_of(type_of(literal)), typeid_of(m.IntegerLiteral))
	testing.expect_value(t, literal.token.literal, "5")
	testing.expect_value(t, literal.value, 5)
}

@(test)
test_let_statement :: proc(t: ^testing.T) {
	tests := []struct {
		input:          string,
		expected_id:    string,
		expected_value: union {
			int,
			bool,
			string,
		},
	}{{"let x = 5;", "x", 5}, {"let y = true;", "y", true}, {"let foobar = y;", "foobar", "y"}}
	for test in tests {
		lexer := m.new_lexer(test.input)
		parser := m.new_parser(&lexer)
		defer m.delete_parser(&parser)
		program := m.parse_program(&parser)
		defer m.delete_program(&program)
		testing.expect_value(t, len(program.statements), 1)
		stmt := program.statements[0].variant.(m.LetStatement)
		switch v in test.expected_value {
		case int:
			check_expression_with_value(int, m.IntegerLiteral, t, &stmt.value, v)
		case bool:
			check_expression_with_value(bool, m.BooleanLiteral, t, &stmt.value, v)
		case string:
			check_expression_with_value(string, m.Identifier, t, &stmt.value, v)
		}
	}
}
@(test)
test_prefix_operators :: proc(t: ^testing.T) {
	tests := [2]struct {
		input:    string,
		operator: m.PrefixOp,
		value:    int,
	}{{"!5;", m.PrefixOp.BANG, 5}, {"-15;", m.PrefixOp.MINUS, 15}}

	for test in tests {
		lexer := m.new_lexer(test.input)
		parser := m.new_parser(&lexer)
		defer m.delete_parser(&parser)
		program := m.parse_program(&parser)
		defer m.delete_program(&program)
		testing.expect_value(t, len(program.statements), 1)
		stmt := program.statements[0].variant.(m.ExpressionStatement)
		expr := stmt.expression.variant.(m.PrefixExpression)
		testing.expect_value(t, expr.operator, test.operator)
		check_expression_with_value(int, m.IntegerLiteral, t, expr.right, test.value)
	}
}

InfixInputTest :: struct {
	input:       string,
	left_value:  union {
		int,
		bool,
	},
	operator:    m.InfixOp,
	right_value: union {
		int,
		bool,
	},
}

check_expression_with_value :: proc($T, $E: typeid, t: ^testing.T, expr: ^m.Expression, value: T) {
	expr_ := expr.variant.(E)
	testing.expect_value(t, expr_.value, value)
	testing.expect_value(t, expr_.token.literal, fmt.tprint(value))
}
check_infix :: proc(
	$T, $E: typeid,
	t: ^testing.T,
	expr: ^m.Expression,
	left: T,
	op: m.InfixOp,
	right: T,
) {
	expr := expr.variant.(m.InfixExpression)
	testing.expect_value(t, expr.operator, op)
	// val_left := test.left_value.(T)
	// val_right := test.right_value.(T)
	check_expression_with_value(T, E, t, expr.left, left)
	check_expression_with_value(T, E, t, expr.right, right)
}


@(test)
test_infix_operators :: proc(t: ^testing.T) {
	tests := []InfixInputTest {
		{"6 + 5;", 6, m.InfixOp.PLUS, 5},
		{"6 - 5;", 6, m.InfixOp.MINUS, 5},
		{"6 * 5;", 6, m.InfixOp.PRODUCT, 5},
		{"6 / 5;", 6, m.InfixOp.DIVIDE, 5},
		{"6 > 5;", 6, m.InfixOp.GT, 5},
		{"6 < 5;", 6, m.InfixOp.LT, 5},
		{"6 == 5;", 6, m.InfixOp.EQ, 5},
		{"6 != 5;", 6, m.InfixOp.NOT_EQ, 5},
		{"true == true", true, m.InfixOp.EQ, true},
		{"true != false", true, m.InfixOp.NOT_EQ, false},
		{"false == false", false, m.InfixOp.EQ, false},
	}

	for test in tests {
		lexer := m.new_lexer(input = test.input)
		parser := m.new_parser(&lexer)
		defer m.delete_parser(&parser)
		program := m.parse_program(&parser)
		defer m.delete_program(&program)
		s := m.to_string(&program)
		defer delete(s)
		// log.debugf("{}", s)

		testing.expect_value(t, len(program.statements), 1)
		stmt := program.statements[0].variant.(m.ExpressionStatement)
		// Assume left value is the same as right value
		switch typeid_of(type_of(test.left_value)) {
		case int:
			check_infix(
				int,
				m.IntegerLiteral,
				t,
				&stmt.expression,
				test.left_value.(int),
				test.operator,
				test.right_value.(int),
			)
		case bool:
			check_infix(
				bool,
				m.BooleanLiteral,
				t,
				&stmt.expression,
				test.left_value.(bool),
				test.operator,
				test.right_value.(bool),
			)
		}
	}
}

@(test)
test_if_statement :: proc(t: ^testing.T) {
	// input := "if (x < y) { x }"
	// input := "if (x < y) { x } else { y }"
	inputs := []string{"if (x < y) { x }", "if (x < y) { x } else { y }"}
	for input in inputs {
		lexer := m.new_lexer(input = input)
		parser := m.new_parser(&lexer)
		defer m.delete_parser(&parser)
		program := m.parse_program(&parser)
		defer m.delete_program(&program)
		s := m.to_string(&program)
		defer delete(s)
		// log.debugf("{}", s)

		testing.expect_value(t, len(program.statements), 1)
		stmt := program.statements[0].variant.(m.ExpressionStatement)
		expr := stmt.expression.variant.(m.IfExpression)
		check_infix(string, m.Identifier, t, expr.condition, "x", m.InfixOp.LT, "y")
		consequence := expr.consequence.statements[0].variant.(m.ExpressionStatement)
		check_expression_with_value(string, m.Identifier, t, &consequence.expression, "x")
		if strings.contains(input, "else") {
			alternative := expr.alternative.statements[0].variant.(m.ExpressionStatement)
			check_expression_with_value(string, m.Identifier, t, &alternative.expression, "y")
		} else {
			testing.expect_value(t, expr.alternative, nil)
		}
	}
}

@(test)
test_operator_precedence_parsing :: proc(t: ^testing.T) {
	tests := []struct {
		input:    string,
		expected: string,
	} {
		{"-a * b", "((-a) * b)"},
		{"!-a", "(!(-a))"},
		{"a + b + c", "((a + b) + c)"},
		{"a + b - c", "((a + b) - c)"},
		{"a * b * c", "((a * b) * c)"},
		{"a * b / c", "((a * b) / c)"},
		{"a + b / c", "(a + (b / c))"},
		{"a + b * c + d / e - f", "(((a + (b * c)) + (d / e)) - f)"},
		{"3 + 4; -5 * 5", "(3 + 4)((-5) * 5)"},
		{"5 > 4 == 3 < 4", "((5 > 4) == (3 < 4))"},
		{"5 < 4 != 3 > 4", "((5 < 4) != (3 > 4))"},
		{"3 + 4 * 5 == 3 * 1 + 4 * 5", "((3 + (4 * 5)) == ((3 * 1) + (4 * 5)))"},
		{"3 + 4 * 5 == 3 * 1 + 4 * 5", "((3 + (4 * 5)) == ((3 * 1) + (4 * 5)))"},
		{"true", "true"},
		{"false", "false"},
		{"3 > 5 == false", "((3 > 5) == false)"},
		{"3 < 5 == true", "((3 < 5) == true)"},
		{"1 + (2 + 3) + 4", "((1 + (2 + 3)) + 4)"},
		{"(5 + 5) * 2", "((5 + 5) * 2)"},
		{"2 / (5 + 5)", "(2 / (5 + 5))"},
		{"-(5 + 5)", "(-(5 + 5))"},
		{"!(true == true)", "(!(true == true))"},
		{"a + add(b * c) + d", "((a + add((b * c))) + d)"},
		{
			"add(a, b, 1, 2 * 3, 4 + 5, add(6, 7 * 8))",
			"add(a, b, 1, (2 * 3), (4 + 5), add(6, (7 * 8)))",
		},
		{"add(a + b + c * d / f + g)", "add((((a + b) + ((c * d) / f)) + g))"},
		{"a * [1, 2, 3, 4][b * c] * d", "((a * ([1, 2, 3, 4][(b * c)])) * d)"},
		{"add(a * b[2], b[1], 2 * [1, 2][1])", "add((a * (b[2])), (b[1]), (2 * ([1, 2][1])))"},
	}
	for test in tests {
		lexer := m.new_lexer(test.input)
		parser := m.new_parser(&lexer)
		program := m.parse_program(&parser)
		defer m.delete_parser(&parser)
		defer m.delete_program(&program)
		s := m.to_string(&program)
		defer delete(s)
		testing.expect_value(t, s, test.expected)
	}
}

@(test)
test_fn_literal_parsing :: proc(t: ^testing.T) {
	input := "fn(x, y) {x + y;}"

	lexer := m.new_lexer(input)
	parser := m.new_parser(&lexer)
	program := m.parse_program(&parser)
	defer m.delete_parser(&parser)
	defer m.delete_program(&program)
	// s := m.to_string(&program)
	// defer delete(s)
	// log.debug(s)

	testing.expect_value(t, len(program.statements), 1)
	stmt := program.statements[0].variant.(m.ExpressionStatement)
	expr := stmt.expression.variant.(m.FunctionLiteral)
	testing.expect_value(t, len(expr.parameters), 2)
	testing.expect_value(t, expr.parameters[0].value, "x")
	testing.expect_value(t, expr.parameters[1].value, "y")
	body := expr.body.statements[0].variant.(m.ExpressionStatement)
	check_infix(string, m.Identifier, t, &body.expression, "x", m.InfixOp.PLUS, "y")
}


@(test)
test_call_parsing :: proc(t: ^testing.T) {
	input := "add(1, 2 * 3, 4 + 5);"
	lexer := m.new_lexer(input)
	parser := m.new_parser(&lexer)
	defer m.delete_parser(&parser)
	program := m.parse_program(&parser)
	defer m.delete_program(&program)

	// s := m.to_string(&program)
	// defer delete(s)
	// log.debug(s)

	testing.expect_value(t, len(program.statements), 1)
	stmt := program.statements[0].variant.(m.ExpressionStatement)

	expr := stmt.expression.variant.(m.CallExpression)
	check_expression_with_value(string, m.Identifier, t, expr.fn, "add")
	testing.expect_value(t, len(expr.args), 3)
	check_expression_with_value(int, m.IntegerLiteral, t, expr.args[0], 1)
	check_infix(int, m.IntegerLiteral, t, expr.args[1], 2, m.InfixOp.PRODUCT, 3)
	check_infix(int, m.IntegerLiteral, t, expr.args[2], 4, m.InfixOp.PLUS, 5)
}

@(test)
test_string_parsing :: proc(t: ^testing.T) {
	input := `"hello world"`
	lexer := m.new_lexer(input)
	parser := m.new_parser(&lexer)
	defer m.delete_parser(&parser)
	program := m.parse_program(&parser)
	defer m.delete_program(&program)

	// s := m.to_string(&program)
	// defer delete(s)
	// log.debug(s)

	testing.expect_value(t, len(program.statements), 1)
	stmt := program.statements[0].variant.(m.ExpressionStatement)
	check_expression_with_value(string, m.StringLiteral, t, &stmt.expression, "hello world")
}

@(test)
test_array_parsing :: proc(t: ^testing.T) {
	input := "[1, 2 * 2, 3 + 3]"
	lexer := m.new_lexer(input)
	parser := m.new_parser(&lexer)
	defer m.delete_parser(&parser)
	program := m.parse_program(&parser)
	defer m.delete_program(&program)


	// s := m.to_string(&program)
	// defer delete(s)
	// log.debug(s)

	stmt := program.statements[0].variant.(m.ExpressionStatement)
	expr, ok := stmt.expression.variant.(m.ArrayLiteral)
	testing.expectf(t, ok, "input: {}", input)
	testing.expect_value(t, len(expr.elements), 3)
	check_expression_with_value(int, m.IntegerLiteral, t, expr.elements[0], 1)
	check_infix(int, m.IntegerLiteral, t, expr.elements[1], 2, m.InfixOp.PRODUCT, 2)
	check_infix(int, m.IntegerLiteral, t, expr.elements[2], 3, m.InfixOp.PLUS, 3)
}

@(test)
test_index_parsing :: proc(t: ^testing.T) {
	input := "myArray[1 + 1]"
	lexer := m.new_lexer(input)
	parser := m.new_parser(&lexer)
	defer m.delete_parser(&parser)
	program := m.parse_program(&parser)
	defer m.delete_program(&program)
	stmt := program.statements[0].variant.(m.ExpressionStatement)
	expr, ok := stmt.expression.variant.(m.IndexExpression)
	testing.expectf(t, ok, "input: {}", input)
	check_expression_with_value(string, m.Identifier, t, expr.left, "myArray")
	check_infix(int, m.IntegerLiteral, t, expr.index, 1, m.InfixOp.PLUS, 1)
}

@(test)
test_parsing_hash_literal :: proc(t: ^testing.T) {
	input := `{"one": 1, "two": 2, "three": 3}`

	lexer := m.new_lexer(input)
	parser := m.new_parser(&lexer)
	defer m.delete_parser(&parser)
	program := m.parse_program(&parser)
	defer m.delete_program(&program)
	stmt := program.statements[0].variant.(m.ExpressionStatement)
	expr, ok := stmt.expression.variant.(m.HashLiteral)
	testing.expectf(t, ok, "input: {}", input)
	testing.expect_value(t, len(expr.keys), 3)
	testing.expect_value(t, len(expr.values), 3)
	expected := map[string]int {
		"one"   = 1,
		"two"   = 2,
		"three" = 3,
	}
	defer delete(expected)

	for &k, i in expr.keys {
		v := expr.values[i]
		exp_v := expected[m.to_string(&k)]
		check_expression_with_value(int, m.IntegerLiteral, t, &v, exp_v)
	}

}

@(test)
test_parsing_empty_hash :: proc(t: ^testing.T) {
	input := "{}"

	lexer := m.new_lexer(input)
	parser := m.new_parser(&lexer)
	defer m.delete_parser(&parser)
	program := m.parse_program(&parser)
	defer m.delete_program(&program)
	stmt := program.statements[0].variant.(m.ExpressionStatement)
	expr, ok := stmt.expression.variant.(m.HashLiteral)
	testing.expect_value(t, len(expr.keys), 0)
	testing.expect_value(t, len(expr.values), 0)
}

@(test)
test_parsing_equations_hash :: proc(t: ^testing.T) {
	input := `{"one": 0 + 1, "two": 10 - 8, "three": 15 / 5}`
	lexer := m.new_lexer(input)
	parser := m.new_parser(&lexer)
	defer m.delete_parser(&parser)
	program := m.parse_program(&parser)
	defer m.delete_program(&program)
	stmt := program.statements[0].variant.(m.ExpressionStatement)
	expr, ok := stmt.expression.variant.(m.HashLiteral)
	testing.expect_value(t, len(expr.keys), 3)
	testing.expect_value(t, len(expr.values), 3)

	tests := map[string]proc(t: ^testing.T, e: m.Expression) {
		"one" = proc(t: ^testing.T, e: m.Expression) {
			e := e
			check_infix(int, m.IntegerLiteral, t, &e, 0, m.InfixOp.PLUS, 1)
		},
		"two" = proc(t: ^testing.T, e: m.Expression) {
			e := e
			check_infix(int, m.IntegerLiteral, t, &e, 10, m.InfixOp.MINUS, 8)
		},
		"three" = proc(t: ^testing.T, e: m.Expression) {
			e := e
			check_infix(int, m.IntegerLiteral, t, &e, 15, m.InfixOp.DIVIDE, 5)
		},
	}
	defer delete(tests)

	for &k, i in expr.keys {
		v := expr.values[i]
		tests[m.to_string(&k)](t, v)
	}
}
