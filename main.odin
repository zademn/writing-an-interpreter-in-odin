package main

import "core:fmt"
import "core:os"
import "core:strings"

foo::proc(c: u8) -> string{
    t: []u8 = {c}
    return strings.clone(string(t))
}

main::proc(){
    // s:= foo(65)
    // fmt.println(s)

    data, ok := os.read_entire_file("example.monkey")
    if !ok{
        fmt.println("Error reading file")
        return 
    }
    content := string(data)
    fmt.printf("%s", content)

    lexer := new_lexer(input=content)

    fmt.println(lexer)

    for{
        tok := next_token(&lexer)
        fmt.println(tok)
        if tok.type == EOF {
            break
        }
    }
}