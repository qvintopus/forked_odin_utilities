#+build !windows
package main

import "core:fmt"
import "core:os"
import "core:strings"
import "core:sys/posix"
import "core:testing"
import "core:time"

// A `kill` (the restart of amsg_start.sh uses it) must end amsg as `--quit` does, exit code 0: a process that dies of the signal itself would leave
// its scratch folder of remote commands behind. The program is built and started for real (the signal handler is process wide).
@(test)
TerminateSignalTest :: proc(t: ^testing.T) {
    folder := fmt.tprintf("%s/amsg_signal_test_%d", strings.trim_right(os.temp_dir(context.temp_allocator) or_else "/tmp", "/"), os.get_pid())
    testing.expect(t, os.make_directory_all(folder) == nil || os.exists(folder))
    defer os.remove_all(folder)
    program := fmt.tprintf("%s/amsg", folder)
    state, _, build_error, error := os.process_exec({command = {"odin", "build", #directory, fmt.tprintf("-out:%s", program), "-o:minimal"}}, context.temp_allocator)
    if error != nil || state.exit_code != 0 {
        fmt.println("SKIPPED: the program could not be built here:", string(build_error))
        return
    }
    // the settings and the files of this run stay in its folder; the environment belongs to the child only: the other tests of this package
    // read the process's own (a password in it turns off the "no password" popup that ScreenSettingsTest waits for)
    environment := []string{fmt.tprintf("AMSG_CONFIG_DIR=%s/settings", folder), "AMSG_PASSWORD=signal-test-password", fmt.tprintf("HOME=%s", folder)}
    channel := fmt.tprintf("signal-test-%d", os.get_pid())
    process, start_error := os.process_start({env = environment, command = {program, channel, "--name", "t", "--headless", "--remote", "nobody", "--no-lan", "--dir", fmt.tprintf("%s/files", folder), "--remote-dir", fmt.tprintf("%s/work", folder)}})
    testing.expect_value(t, start_error, nil)
    if start_error != nil {
        return
    }
    time.sleep(2 * time.Second)
    testing.expect(t, posix.kill(posix.pid_t(process.pid), .SIGTERM) == .OK)
    ended, wait_error := os.process_wait(process, 10 * time.Second)
    if wait_error != nil {
        _ = os.process_kill(process)
        _, _ = os.process_wait(process)
        testing.fail_now(t, "amsg did not end within 10 s of SIGTERM")
    }
    testing.expect(t, ended.exited, "ended by the signal itself, not through Exit")
    testing.expect_value(t, ended.exit_code, 0)
}
