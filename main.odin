package main

import "core:fmt"
import "core:os"
import "core:strings"

main :: proc() {

	// # Read from file and parse
	// data, ok := os.read_entire_file("example.monkey")
	// if !ok{
	//     fmt.println("Error reading file")
	//     return
	// }
	// content := string(data)
	// fmt.printf("%s", content)

	// lexer := new_lexer(input=content)

	// fmt.println(lexer)

	// for{
	//     tok := next_token(&lexer)
	//     fmt.println(tok)
	//     if tok.type == EOF {
	//         break
	//     }
	// }

	// # REPL
	// repl_start(os.stdin, os.stdout)
	// for {

	//     buf: [256]byte
	//     fmt.println("Please enter some text:")
	//     n, err := os.read(os.stdin, buf[:])
	//     if err != nil {
	//         fmt.eprintln("Error reading: ", err)
	//         return
	//     }
	//     str := string(buf[:n])
	//     fmt.println("Outputted text:", str)
	// }

	// #Parser


	// data, ok := os.read_entire_file("example_parse.monkey")
	// if !ok {
	// 	fmt.println("Error reading file")
	// 	return
	// }
	// content := string(data)
	// fmt.printf("%s", content)

	// lexer := new_lexer(input = content)
	// parser := new_parser(&lexer)
	// program := parse_program(&parser)
	// fmt.printfln("%v", program)
}
