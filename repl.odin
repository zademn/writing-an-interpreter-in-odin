package main

import "core:fmt"
import "core:os"
import "core:prof/spall"

PROMPT :: ">> "

repl_start :: proc(inp: os.Handle, out: os.Handle) {
	for {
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
		lexer := new_lexer(string(buf[:n_read]))
		// for tok := lexer_next_token(&lexer); tok.type != EOF; tok = lexer_next_token(&lexer) {
		// 	fmt.printfln("{}", tok)
		// }
		parser := new_parser(&lexer)
		defer delete_parser(&parser)
		program := parse_program(&parser)
		defer delete_program(&program)
		if len(parser.errors) > 0 {
			fmt.println(parser.errors)
		}
		s := to_string(&program)
		defer delete(s)

		fmt.println(s)

	}
}
