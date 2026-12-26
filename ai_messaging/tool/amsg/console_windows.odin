package main

import "core:os"
import "core:sys/windows"

// The console reads what is printed as UTF-8 (the question box, other languages in answers), not as the system's old code page.
ConsoleUtf8 :: proc() {
    windows.SetConsoleOutputCP(.UTF8)
}

// What stdin sent (a pipe, or a console when the screen is not used): waits for at least one byte.
ConsoleRead :: proc(buffer: []byte) -> (length: int, ok: bool) {
    count, error := os.read(os.stdin, buffer)
    return count, error == nil && count > 0
}

// A stopped process on Windows gets no signal to answer: nothing to install.
ConsoleSignalsInstall :: proc() {
}

ConsoleTerminateRequested :: proc() -> bool {
    return false
}
