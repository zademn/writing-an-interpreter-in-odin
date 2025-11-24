package main

import "core:fmt"
import "core:os"
import "core:strings"

PROMPT :: ">> "

repl_start :: proc(inp: os.Handle, out: os.Handle) {
	env := Environment {
		store = make(map[string]Object),
	}
	defer delete_env(&env)
	inputs: [dynamic]string
	defer delete(inputs)
	for {
		// Scan the input
		buf: [1024]u8
		fmt.printf(PROMPT)
		n_read, err := os.read(fd = inp, data = buf[:])
		if err != nil {
			fmt.eprintln("Error reading from input")
			return
		}
		if n_read == 1 {
			return
		}
		fmt.printfln("%d bytes read from input", n_read)
		// Parse the input
		append(&inputs, strings.clone(string(buf[:n_read])))
		lexer := new_lexer(inputs[len(inputs) - 1])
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
		switch v in obj.variant {
		case Empty:
		case Integer, Boolean, Null, ReturnValue, Error, Function, String:
			fmt.printfln("Result: %v", inspect_object(&obj))
		}
	}
}
