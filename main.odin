package main

import "core:fmt"
import "core:os"
import "core:strings"

exec :: proc(input: string) {
	env := Environment{}
	defer delete_env(&env)
	lexer := new_lexer(input)
	parser := new_parser(&lexer)
	// defer delete_parser(&parser)
	program := parse_program(&parser)
	// defer delete_program(&program)
	if len(parser.errors) > 0 {
		fmt.println(parser.errors)
	}
	// s := to_string(&program)
	// defer delete(s)
	// fmt.println(s)

	// Evaluate the input
	obj := eval(Node{program}, &env)
	fmt.printfln("{}", inspect_object(&obj))
}

main :: proc() {
	// # REPL
	if len(os.args) != 2 do fmt.eprintfln("Expected 1 arg, got {}", len(os.args) - 1)
	else if os.args[1] == "repl" do repl_start(os.stdin, os.stdout)
	else if input, ok := os.read_entire_file(os.args[1]); ok do exec(string(input))
	else do fmt.eprintf("Can't open file {}", os.args[1])
}
