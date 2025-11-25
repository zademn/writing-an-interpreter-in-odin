#+feature dynamic-literals
package tests

import m ".."
import "core:log"
import "core:strings"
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
		{`"Hello" - "World"`, "unknown operator: STRING - STRING"},
		{`{"name": "Monkey"}[fn(x) { x }];`, "unusable as hash key: FUNCTION"},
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
test_eval_call :: proc(t: ^testing.T) {
	tests := []struct {
		input:    string,
		expected: int,
	} {
		{"let identity = fn(x) { x; }; identity(5);", 5},
		{"let identity = fn(x) { return x; }; identity(5);", 5},
		{"let double = fn(x) { x * 2; }; double(5);", 10},
		{"let add = fn(x, y) { x + y; }; add(5, 5);", 10},
		{"let add = fn(x, y) { x + y; }; add(5 + 5, add(5, 5));", 20},
		{"fn(x) { x; }(5)", 5},
	}
	for test in tests {
		obj := check_eval(test.input)
		check_general_object(m.Integer, int, t, obj, test.expected, test.input)
	}
}

@(test)
test_eval_call2 :: proc(t: ^testing.T) {
	tests := []struct {
		inputs:   []string,
		expected: int,
	} {
		{{"let identity = fn(x) { x; };", "identity(5);"}, 5},
		// {"let identity = fn(x) { return x; }; identity(5);", 5},
		// {"let double = fn(x) { x * 2; }; double(5);", 10},
		{{"let add = fn(x, y) { x + y; };", "add(2, 3);"}, 5},
		{{"let add = fn(x, y) { x + y; };", "add(5 + 5, add(5, 5));"}, 20},
	}
	for test in tests {
		obj: m.Object
		env := m.Environment{}
		defer m.delete_env(&env)
		for input in test.inputs {
			lexer := m.new_lexer(input)
			parser := m.new_parser(&lexer)
			defer m.delete_parser(&parser)
			program := m.parse_program(&parser)
			defer m.delete_program(&program)
			obj = m.eval(m.Node{program}, &env)
		}
		inp_join := strings.join(test.inputs, " | ")
		defer delete(inp_join)
		check_general_object(m.Integer, int, t, obj, test.expected, inp_join)
	}
}

@(test)
test_eval_closures :: proc(t: ^testing.T) {
	input := `
		let newAdder = fn(x) {
		fn(y) { x + y };
		};
		let addTwo = newAdder(2);
		addTwo(2);`

	obj := check_eval(input)
	check_general_object(m.Integer, int, t, obj, 4, input)
}

@(test)
test_eval_string :: proc(t: ^testing.T) {
	input := `"Hello world!"`
	obj := check_eval(input)
	check_general_object(m.String, string, t, obj, "Hello world!", input)
}

@(test)
test_eval_string_concat :: proc(t: ^testing.T) {
	input := `"Hello" + " " + "World!"`
	obj := check_eval(input)
	check_general_object(m.String, string, t, obj, "Hello World!", input)
}

@(test)
test_eval_builtins :: proc(t: ^testing.T) {
	tests := []struct {
		input:    string,
		expected: union {
			int,
			string,
		},
	} {
		{`len("")`, 0},
		{`len("four")`, 4},
		{`len("hello world")`, 11},
		{`len(1)`, "argument to `len` not supported, got INTEGER"},
		{`len("one", "two")`, "wrong number of arguments. got=2, want=1"},
	}

	for test in tests {
		obj := check_eval(test.input)
		switch v in test.expected {
		case int:
			check_general_object(m.Integer, int, t, obj, v, test.input)
		case string:
			check_general_object(m.Error, string, t, obj, v, test.input)
		}
	}
}
@(test)
test_eval_array_literals :: proc(t: ^testing.T) {
	input := "[1, 2 * 2, 3 + 3]"
	obj := check_eval(input)
	res, ok := obj.variant.(m.Array)
	testing.expectf(t, ok, "input = {}", input)
	testing.expect_value(t, len(res.elements), 3)
	check_general_object(m.Integer, int, t, res.elements[0], 1, "1")
	check_general_object(m.Integer, int, t, res.elements[1], 4, "2 * 2")
	check_general_object(m.Integer, int, t, res.elements[2], 6, "3 + 3")
}

@(test)
test_eval_array_index :: proc(t: ^testing.T) {
	tests := []struct {
		input:    string,
		expected: int,
	} {
		{"[1, 2, 3][0]", 1},
		{"[1, 2, 3][1]", 2},
		{"[1, 2, 3][2]", 3},
		{"let i = 0; [1][i];", 1},
		{"[1, 2, 3][1 + 1];", 3},
		{"let myArray = [1, 2, 3]; myArray[2];", 3},
		{"let myArray = [1, 2, 3]; myArray[0] + myArray[1] + myArray[2];", 6},
		{"let myArray = [1, 2, 3]; let i = myArray[0]; myArray[i]", 2},
		{"[1, 2, 3][3]", -1},
		{"[1, 2, 3][-1]", -1},
	}

	for test in tests {
		obj := check_eval(test.input)
		if test.expected != -1 {
			check_general_object(m.Integer, int, t, obj, test.expected, test.input)
		} else {
			obj_n, ok := obj.variant.(m.Null)
			testing.expect(t, ok, test.input)
			testing.expect_value(t, obj_n, m.NULL)
		}
	}
}

@(test)
test_eval_hash :: proc(t: ^testing.T) {
	input := `let two = "two";
	{
	"one": 10 - 9,
	two: 1 + 1,
	"thr" + "ee": 6 / 2,
	4: 4,
	true: 5,
	false: 6
	}`
	obj := check_eval(input)
	result, ok := obj.variant.(m.Hash)
	testing.expect(t, ok, input)
	expected := map[m.HashKey]int {
		m.hash_obj(&m.String{value = "one"}) = 1,
		m.hash_obj(&m.String{value = "two"}) = 2,
		m.hash_obj(&m.String{value = "three"}) = 3,
		m.hash_obj(&m.Integer{value = 4}) = 4,
		m.hash_obj(&m.Boolean{true}) = 5,
		m.hash_obj(&m.Boolean{false}) = 6,
	}
	testing.expect_value(t, len(result.pairs), len(expected))
	for e_key, e_value in expected {
		pair, ok := result.pairs[e_key]
		testing.expectf(t, ok, "{}", e_key.value)
		check_general_object(m.Integer, int, t, pair.value, e_value, input)
	}
}

@(test)
test_hash_index_expressions :: proc(t: ^testing.T) {
	tests := []struct {
		input:    string,
		expected: int,
	} {
		{`{"foo": 5}["foo"]`, 5},
		{`{"foo": 5}["bar"]`, -1},
		{`let key = "foo"; {"foo": 5}[key]`, 5},
		{`{}["foo"]`, -1},
		{`{5: 5}[5]`, 5},
		{`{true: 5}[true]`, 5},
		{`{false: 5}[false]`, 5},
	}
	for test in tests {
		obj := check_eval(test.input)
		if test.expected != -1 {
			check_general_object(m.Integer, int, t, obj, test.expected, test.input)
		} else {
			obj_n, ok := obj.variant.(m.Null)
			testing.expect(t, ok, test.input)
			testing.expect_value(t, obj_n, m.NULL)
		}
	}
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
