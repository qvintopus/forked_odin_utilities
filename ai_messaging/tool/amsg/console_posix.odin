#+build !windows
package main

import "core:os"
import "core:sys/posix"
import "core:sync"

// A terminal here reads UTF-8 already.
ConsoleUtf8 :: proc() {
}

// What stdin sent (a pipe, or a terminal when the screen is not used): waits for at least one byte.
ConsoleRead :: proc(buffer: []byte) -> (length: int, ok: bool) {
    count, error := os.read(os.stdin, buffer)
    return count, error == nil && count > 0
}

// Set by SIGTERM / SIGHUP (`kill`, a closed terminal, the restart of amsg_start.sh): the main loop then closes the session as `--quit` does, which
// removes the scratch folder of remote commands and stops what they started. Without it such a stop left both behind.
terminate_requested: bool

ConsoleSignalsInstall :: proc() {
    handler :: proc "c" (signal: posix.Signal) {
        sync.atomic_store(&terminate_requested, true)
    }
    posix.signal(.SIGTERM, handler)
    posix.signal(.SIGHUP, handler)
}

ConsoleTerminateRequested :: proc() -> bool {
    return sync.atomic_load(&terminate_requested)
}
