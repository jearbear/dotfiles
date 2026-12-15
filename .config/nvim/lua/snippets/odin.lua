return {
    { prefix = "pr", body = "${1} :: proc(${2}) -> ${3} {\n\t${0}\n}" },
    { prefix = "p", body = "fmt.println(${0})" },
    { prefix = "i", body = 'import "${0}"' },
    { prefix = "ib", body = 'import "base:${0}"' },
    { prefix = "ic", body = 'import "core:${0}"' },
    { prefix = "a", body = "assert(${0})" },
}
