package tests

import m ".."
import "core:log"
import "core:testing"
check_eval :: proc(input: string) -> m.Object {
	lexer := m.new_lexer(input)
	parser := m.new_parser(&lexer)
	defer m.delete_parser(&parser)
	env := m.Environment{}
	defer m.delete_env(&env)
	program := m.parse_program(&parser)
	defer m.delete_program(&program)
	return m.eval(m.Node{program}, &env)
}

check_general_object :: proc(
	$O, $T: typeid,
	t: ^testing.T,
	obj: m.Object,
	expected: T,
	test_input: string,
) {
	res, ok := obj.variant.(O)
	testing.expectf(t, ok, "{} {}", test_input, typeid_of(type_of(res)))
	if res.value != expected do log.error("Test input:", test_input)
	testing.expect_value(t, res.value, expected)
}


// check_integer_object :: proc(t: ^testing.T, obj: m.Object, expected: int) {
// 	res, ok := obj.variant.(m.Integer)
// 	testing.expect(t, ok)
// 	testing.expect_value(t, res.value, expected)
// }
@(test)
test_eval_int_expr :: proc(t: ^testing.T) {
	tests := []struct {
		input:    string,
		expected: int,
	} {
		{"5", 5},
		{"10", 10},
		{"-5", -5},
		{"-10", -10},
		{"5 + 5 + 5 + 5 - 10", 10},
		{"2 * 2 * 2 * 2 * 2", 32},
		{"-50 + 100 + -50", 0},
		{"5 * 2 + 10", 20},
		{"5 + 2 * 10", 25},
		{"20 + 2 * -10", 0},
		{"50 / 2 * 2 + 10", 60},
		{"2 * (5 + 10)", 30},
		{"3 * 3 * 3 + 10", 37},
		{"3 * (3 * 3) + 10", 37},
		{"(5 + 10 * 2 + 15 / 3) * 2 + -10", 50},
	}
	for test in tests {
		obj := check_eval(test.input)
		check_general_object(m.Integer, int, t, obj, test.expected, test.input)
	}
}

@(test)
test_eval_boolean_expr :: proc(t: ^testing.T) {
	tests := []struct {
		input:    string,
		expected: bool,
	} {
		{"true", true},
		{"false", false},
		{"1 < 2", true},
		{"1 > 2", false},
		{"1 < 1", false},
		{"1 > 1", false},
		{"1 == 1", true},
		{"1 != 1", false},
		{"1 == 2", false},
		{"1 != 2", true},
		{"true == true", true},
		{"false == false", true},
		{"true == false", false},
		{"true != false", true},
		{"false != true", true},
		{"(1 < 2) == true", true},
		{"(1 < 2) == false", false},
		{"(1 > 2) == true", false},
		{"(1 > 2) == false", true},
	}
	for test in tests {
		obj := check_eval(test.input)
		check_general_object(m.Boolean, bool, t, obj, test.expected, test.input)
	}
}


@(test)
test_eval_prefix_expr :: proc(t: ^testing.T) {
	tests := []struct {
		input:    string,
		expected: bool,
	} {
		{"!true", false},
		{"!false", true},
		{"!5", false},
		{"!!true", true},
		{"!!false", false},
		{"!!5", true},
	}
	for test in tests {
		obj := check_eval(test.input)
		check_general_object(m.Boolean, bool, t, obj, test.expected, test.input)

	}
}

@(test)
test_eval_if :: proc(t: ^testing.T) {
	tests := []struct {
		input:    string,
		expected: int,
	} {
		{"if (true) { 10 }", 10},
		{"if (false) { 10 }", -1},
		{"if (1) { 10 }", 10},
		{"if (1 < 2) { 10 }", 10},
		{"if (1 > 2) { 10 }", -1},
		{"if (1 > 2) { 10 } else { 20 }", 20},
		{"if (1 < 2) { 10 } else { 20 }", 10},
	}

	for test in tests {
		obj := check_eval(test.input)
		if test.expected != -1 {
			int_obj, ok := obj.variant.(m.Integer)
			check_general_object(m.Integer, int, t, obj, test.expected, test.input)
		} else {
			obj_n, ok := obj.variant.(m.Null)
			testing.expect(t, ok, test.input)
			testing.expect_value(t, obj_n, m.NULL)
		}
	}
}

@(test)
test_eval_return :: proc(t: ^testing.T) {
	tests := []struct {
		input:    string,
		expected: int,
	} {
		{"return 10;", 10},
		{"return 10; 9;", 10},
		{"return 2 * 5; 9;", 10},
		{"9; return 2 * 5; 9;", 10},
		{`if (10 > 1) {
			if (10 > 1) {
			return 10;
			}
			129
			return 1;
			}`, 10},
	}

	for test in tests {
		obj := check_eval(test.input)
		// defer m.delete_object(&obj)
		check_general_object(m.Integer, int, t, obj, test.expected, test.input)
	}
}

@(test)
test_error_handling :: proc(t: ^testing.T) {
	tests := []struct {
		input:    string,
		expected: string,
	} {
		{"5 + true;", "type mismatch: INTEGER + BOOLEAN"},
		{"5 + true; 5;", "type mismatch: INTEGER + BOOLEAN"},
		{"-true", "unknown operator: -BOOLEAN"},
		{"true + false;", "unknown operator: BOOLEAN + BOOLEAN"},
		{"5; true + false; 5", "unknown operator: BOOLEAN + BOOLEAN"},
		{"if (10 > 1) { true + false; }", "unknown operator: BOOLEAN + BOOLEAN"},
		{"foobar", "identifier not found: foobar"},
		{
			`
			if (10 > 1) {
			if (10 > 1) {
			return true + false;
			}
			return 1;
			}
			`,
			"unknown operator: BOOLEAN + BOOLEAN",
		},
	}

	for test in tests {
		obj := check_eval(test.input)
		check_general_object(m.Error, string, t, obj, test.expected, test.input)
	}
}

@(test)
test_eval_let_statements :: proc(t: ^testing.T) {
	tests := []struct {
		input:    string,
		expected: int,
	} {
		{"let a = 5; a;", 5},
		{"let a = 5 * 5; a;", 25},
		{"let a = 5; let b = a; b;", 5},
		{"let a = 5; let b = a; let c = a + b + 5; c;", 15},
	}
	for test in tests {
		obj := check_eval(test.input)
		check_general_object(m.Integer, int, t, obj, test.expected, test.input)
	}
}

@(test)
test_eval_function :: proc(t: ^testing.T) {
	input := "fn(x) { x + 2; };"
	obj := check_eval(input)
	defer m.delete_object(&obj)
	fn, ok := obj.variant.(m.Function)
	testing.expect(t, ok)
	testing.expect_value(t, len(fn.parameters), 1)
	testing.expect_value(t, fn.parameters[0].value, "x")
	s := m.to_string(fn.body)
	defer delete(s)
	testing.expect_value(t, s, "(x + 2)")
}

@(test)
test_foo :: proc(t: ^testing.T) {

	foo :: proc() -> ^int {
		y := new_clone(10)
		free(y)
		return y
	}
	z := foo()
	log.debug(z^)
}
