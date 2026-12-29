package watchdog

// Tests of 003-runtime-gaps-between-preemption-signals.patch: how long Go's collector takes to stop a goroutine whose thread
// is slow to come back from a signal, and one that a signal seldom meets where it can be stopped. Standard library alone, for
// linux/amd64 and linux/arm64; build it with the Go that has the patches, together with watchdog_test.go:
//
//	GO111MODULE=off go test -c -o patches.test watchdog_test.go suspend_test.go && ./patches.test -test.v -test.run Collector
//
// What they said in December 2026, Go 1.26.12 with 001 and 002:
//
//	                                       arm64 (Neoverse N1)       amd64
//	without 003                            both fail                 both pass
//	100 us between two signals, no more    SlowSignals passes, Copies fails, on both
//	with 003                               both pass                 both pass
//
// So the fault itself shows on arm64 alone. They need three processors or more and four P: with fewer Go's collector has no
// whole worker, and nobody waits for the goroutine.

import (
	"fmt"
	"os"
	"os/exec"
	"runtime"
	"runtime/debug"
	"sort"
	"strconv"
	"strings"
	"syscall"
	"testing"
	"time"
	"unsafe"
)

func init() { // the second process: the load and the collections
	mode := os.Getenv("SUSPEND_MODE")
	if mode == "" {
		return
	}
	us, _ := strconv.Atoi(os.Getenv("SUSPEND_US"))
	fmt.Println(collections(mode, time.Duration(us)*time.Microsecond))
	os.Exit(0)
}

// signal takes the time of one signal of a thread to itself, the way back included.
func signal() time.Duration {
	runtime.LockOSThread()
	defer runtime.UnlockOSThread()
	pid, tid := syscall.Getpid(), syscall.Gettid()
	best := time.Hour
	for range 20 {
		t := time.Now()
		for range 100 {
			syscall.RawSyscall(syscall.SYS_TGKILL, uintptr(pid), uintptr(tid), uintptr(syscall.SIGURG))
		}
		best = min(best, time.Since(t)/100)
	}
	return best
}

// slowSignals makes the way back from every signal handler longer until a signal takes want: a seccomp filter for all
// threads that divides a number a few thousand times before it lets rt_sigreturn pass. Everything else is as fast as ever.
func slowSignals(want time.Duration) error {
	nr := uint32(15) // rt_sigreturn on amd64
	call := uintptr(317)
	if runtime.GOARCH == "arm64" {
		nr, call = 139, 277
	}
	const prSetNoNewPrivs, setModeFilter, tsync = 38, 1, 1
	if _, _, e := syscall.AllThreadsSyscall(syscall.SYS_PRCTL, prSetNoNewPrivs, 1, 0); e != 0 {
		return e
	}
	for range 16 {
		if signal() >= want {
			return nil
		}
		f := []syscall.SockFilter{
			{Code: syscall.BPF_LD | syscall.BPF_W | syscall.BPF_ABS}, // the number of the call
			{Code: syscall.BPF_JMP | syscall.BPF_JEQ | syscall.BPF_K, Jt: 1, K: nr},
			{Code: syscall.BPF_RET | syscall.BPF_K, K: 0x7fff0000},          // allow
			{Code: syscall.BPF_LD | syscall.BPF_W | syscall.BPF_ABS, K: 16}, // an argument, or the kernel remembers the answer
		}
		for range 1000 {
			f = append(f, syscall.SockFilter{Code: syscall.BPF_ALU | syscall.BPF_DIV | syscall.BPF_K, K: 3})
		}
		f = append(f, syscall.SockFilter{Code: syscall.BPF_RET | syscall.BPF_K, K: 0x7fff0000})
		p := syscall.SockFprog{Len: uint16(len(f)), Filter: &f[0]}
		if r, _, e := syscall.Syscall(call, setModeFilter, tsync, uintptr(unsafe.Pointer(&p))); e != 0 || r != 0 {
			return fmt.Errorf("seccomp: %v, thread %d", e, r)
		}
	}
	return fmt.Errorf("a signal takes %v, want %v", signal(), want)
}

// collections runs one goroutine in calls the runtime does not know of ("raw", 1 MB from memory, about 0.1 ms) or two in
// copies of 4 KB, whose assembly no signal can stop ("copy"), and says how long half and nine of ten of 60 collections
// took. A signal takes at least as long as slow says.
func collections(mode string, slow time.Duration) string {
	debug.SetGCPercent(-1)
	if slow > 0 {
		if err := slowSignals(slow); err != nil {
			return "skip: " + err.Error()
		}
	}
	fd, err := syscall.Open("/dev/zero", syscall.O_RDONLY, 0)
	if err != nil {
		return "skip: " + err.Error()
	}
	loops := 1
	if mode == "copy" {
		loops = 2
	}
	for range loops {
		a, b := make([]byte, 1<<20), make([]byte, 4096)
		go func() {
			for mode == "raw" {
				read(fd, a)
			}
			copies(a[:4096], b)
		}()
	}
	var took []time.Duration
	for range 60 {
		time.Sleep(10 * time.Millisecond)
		t := time.Now()
		runtime.GC()
		took = append(took, time.Since(t))
	}
	sort.Slice(took, func(i, j int) bool { return took[i] < took[j] })
	return fmt.Sprintln("took", took[30].Microseconds(), took[54].Microseconds(), signal())
}

//go:noinline
func read(fd int, b []byte) {
	syscall.RawSyscall(syscall.SYS_READ, uintptr(fd), uintptr(unsafe.Pointer(&b[0])), uintptr(len(b)))
}

//go:noinline
func copies(a, b []byte) {
	for {
		copy(a, b)
	}
}

// second runs collections in a process of its own and returns what half and what nine of ten took, the best of three runs:
// another program on the processors makes a run longer, never shorter.
func second(t *testing.T, mode string, slow time.Duration, env ...string) (half, nine time.Duration) {
	half, nine = time.Hour, time.Hour
	for range 3 {
		p := exec.Command(os.Args[0])
		p.Env = append(append(os.Environ(), "GOMAXPROCS=4", "SUSPEND_MODE="+mode, fmt.Sprint("SUSPEND_US=", slow.Microseconds())), env...)
		p.Stderr = os.Stderr
		out, err := p.Output()
		check(t, err)
		var h, n int64
		var signal string
		if k, _ := fmt.Sscan(strings.TrimPrefix(string(out), "took "), &h, &n, &signal); k < 3 {
			t.Skip(strings.TrimSpace(string(out)))
		}
		t.Logf("%s %v: half of the collections within %d us, nine of ten within %d us; a signal takes %s", mode, env, h, n, signal)
		half, nine = min(half, time.Duration(h)*time.Microsecond), min(nine, time.Duration(n)*time.Microsecond)
	}
	return half, nine
}

func needs(t *testing.T) {
	if runtime.GOARCH != "amd64" && runtime.GOARCH != "arm64" || runtime.NumCPU() < 3 {
		t.Skip("needs amd64 or arm64 and three processors")
	}
}

// Signals that take 8 us each, beside a goroutine in long raw calls: a collection may not take much longer than one that
// sends no signals at all (and waits for the end of the call). Without the patch Go sends the next signal before the
// thread is back from the last one, and the goroutine stands still.
func TestCollectorSlowSignals(t *testing.T) {
	needs(t)
	with, _ := second(t, "raw", 8*time.Microsecond)
	without, _ := second(t, "raw", 8*time.Microsecond, "GODEBUG=asyncpreemptoff=1")
	if limit := 3*without + time.Millisecond; with > limit {
		t.Errorf("half of the collections within %v, want %v at the most (%v without signals)", with, limit, without)
	}
}

// Copies of 4 KB, whose assembly no signal can stop: the collector has to ask often enough to meet the goroutine between
// two of them. A longer pause alone makes this worse, because Go does not repeat a signal that it held back; the patch does.
func TestCollectorCopies(t *testing.T) {
	needs(t)
	if _, nine := second(t, "copy", 0); nine > 200*time.Millisecond {
		t.Errorf("nine of ten collections within %v, want 200ms at the most", nine)
	}
}
