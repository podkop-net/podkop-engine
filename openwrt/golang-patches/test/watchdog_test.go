// Package watchdog tests what 002-runtime-watchdog-sleeps-1ms.patch does to a program whose processors of Go (the P)
// all sit in system calls while somebody asks it something. Standard library alone; build it with the Go that has
// the patches:
//
//	GO111MODULE=off go test -c -o watchdog.test watchdog_test.go && ./watchdog.test -test.v
//
// For 32-bit MIPS: GOARCH=mipsle GOMIPS=softfloat, and run it with qemu-mipsel, whose path the test gets in QEMU.
//
// The test starts itself a second time. That second process has the load and answers over pipes, the first one only
// asks and holds the clock, so the runtime under test decides neither when a question comes nor when the time is read.
package watchdog

import (
	"fmt"
	"io"
	"os"
	"os/exec"
	"sort"
	"strconv"
	"syscall"
	"testing"
	"time"
)

func TestMain(m *testing.M) {
	if n, _ := strconv.Atoi(os.Getenv("WATCHDOG_LOAD")); n > 0 {
		us, _ := strconv.Atoi(os.Getenv("WATCHDOG_US"))
		load(n, int64(us))
	}
	os.Exit(m.Run())
}

func load(n int, us int64) {
	for i := 0; i < n; i++ {
		go func() {
			for {
				t := syscall.NsecToTimespec(us * 1000)
				syscall.Nanosleep(&t, nil)
			}
		}()
	}
	syscall.SetNonblock(3, true) // so that Go's poller waits for the questions, as for a socket
	questions, answers := os.NewFile(3, "questions"), os.NewFile(4, "answers")
	for b := make([]byte, 1); ; {
		if _, err := questions.Read(b); err != nil {
			os.Exit(0)
		}
		answers.Write(b)
	}
}

func check(t *testing.T, err error) {
	if err != nil {
		t.Helper()
		t.Fatal(err)
	}
}

// answers: half, 99 of 100 and all of the answers came within so much time, beside n goroutines in calls of us
// microseconds on so many P.
func answers(t *testing.T, slots, n, us int) (p50, p99, longest time.Duration) {
	args := []string{os.Args[0]}
	if q := os.Getenv("QEMU"); q != "" {
		args = []string{q, os.Args[0]}
	}
	inRead, in, err := os.Pipe()
	check(t, err)
	out, outWrite, err := os.Pipe()
	check(t, err)
	c := exec.Command(args[0], args[1:]...)
	c.Env = append(os.Environ(), fmt.Sprint("GOMAXPROCS=", slots), fmt.Sprint("WATCHDOG_LOAD=", n), fmt.Sprint("WATCHDOG_US=", us))
	c.ExtraFiles, c.Stderr = []*os.File{inRead, outWrite}, os.Stderr
	check(t, c.Start())
	inRead.Close()
	outWrite.Close()
	defer func() { c.Process.Kill(); c.Wait(); in.Close(); out.Close() }()
	var took []time.Duration
	b, random := make([]byte, 1), uint32(2463534242)
	for i := -50; i < 800; i++ { // the first fifty do not count
		random ^= random << 13
		random ^= random >> 17
		random ^= random << 5
		time.Sleep(4500*time.Microsecond + time.Duration(random%1000)*time.Microsecond) // never in step with the watchdog
		start := time.Now()
		_, err = in.Write(b)
		check(t, err)
		_, err = io.ReadFull(out, b)
		check(t, err)
		if i >= 0 {
			took = append(took, time.Since(start))
		}
	}
	sort.Slice(took, func(i, j int) bool { return took[i] < took[j] })
	return took[len(took)/2], took[len(took)*99/100], took[len(took)-1]
}

// More goroutines in calls that are shorter than the watchdog's pause of 1 ms than Go has P.
//
// Calls of 300 us: Go ends the turn of a goroutine that computes after 10 ms (forcePreemptNS); who waits for one that does
// nothing but system calls must not wait longer than that. A pause of 1 ms whatever the others do breaks this rule.
//
// Calls of 50 us keep every P busy, and only the looks of the watchdog end the turns, so half of the answers show how
// often it looks. With Go's own pauses and with the patch it is 0.2 ms on arm64 and 0.4 to 0.5 ms on amd64, and 1.7 and
// 6.5 ms with a pause of 1 ms and one second look behind it (measured in December 2026). Under qemu's user mode
// (mipsle) the calls take longer: 4.4 ms with the patch and with the usleep of 001 alone, 10 to 11 ms with that pause.
func TestQuestionBesideShortCalls(t *testing.T) {
	half := time.Millisecond
	if os.Getenv("QEMU") != "" {
		half = 7 * time.Millisecond
	}
	for _, c := range []struct {
		slots, n, us int
		half, most   time.Duration // what half and what 99 of 100 answers may take, 0: no limit
	}{
		{4, 8, 300, 0, 10 * time.Millisecond},
		{2, 4, 300, 0, 10 * time.Millisecond},
		{4, 8, 50, half, 0},
	} {
		t.Run(fmt.Sprintf("%dP_%dx%dus", c.slots, c.n, c.us), func(t *testing.T) {
			p50, p99, longest := answers(t, c.slots, c.n, c.us)
			t.Logf("half of the answers within %v, 99 of 100 within %v, all within %v", p50, p99, longest)
			if c.half > 0 && p50 > c.half {
				t.Errorf("half of the answers within %v, want %v at the most", p50, c.half)
			}
			if c.most > 0 && p99 > c.most {
				t.Errorf("99 of 100 answers within %v, want %v at the most", p99, c.most)
			}
		})
	}
}
