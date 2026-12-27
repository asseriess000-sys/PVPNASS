package bridge

import (
	"context"
	"errors"
	"io"
	"sync/atomic"
	"syscall"
	"testing"
)

func TestReserveCheckOnlyKnownFailedRouteBeforeReply(t *testing.T) {
	if ReserveBytes(true) != -1 || ReserveBytes(false) != -1 {
		t.Fatal("an unavailable TUN cannot provide traffic evidence")
	}
	first, second := new(atomic.Int64), new(atomic.Int64)
	owner := &sessionLimits{outputs: outboundCounters{first, nil, second}}
	for _, row := range []struct {
		counter              *atomic.Int64
		err                  error
		connected, cancelled bool
		want                 int64
	}{
		{first, io.EOF, false, false, 1},
		{second, context.DeadlineExceeded, false, false, 3},
		{second, syscall.ECONNRESET, false, false, 3},
		{nil, context.DeadlineExceeded, false, false, 0},
		{new(atomic.Int64), io.EOF, false, false, 0},
		{first, errors.New("invalid probe response"), false, false, 0},
		{first, errors.New("invalid certificate"), false, false, 0},
		{first, nil, false, false, 0},
		{first, context.DeadlineExceeded, true, false, 0},
		{first, io.EOF, true, false, 0},
		{first, io.EOF, false, true, 0},
		{second, context.Canceled, false, false, 0},
	} {
		ctx, cancel := context.WithCancel(context.Background())
		p := &ActiveCheck{owner: owner, ctx: ctx}
		if row.cancelled {
			cancel()
		}
		p.selectRoute(row.counter)
		p.noteFailure(row.err, row.connected)
		cancel()
		if got := p.FailedRoute(); got != row.want {
			t.Fatalf("failure classification got %d, want %d", got, row.want)
		}
	}
	for _, status := range []int64{checkDirect, checkBlocked, checkLimit, checkInactive} {
		p := &ActiveCheck{owner: owner, ctx: context.Background()}
		p.route.Store(status)
		p.selectRoute(first)
		p.noteFailure(io.EOF, false)
		if p.FailedRoute() != 0 {
			t.Fatal("unconfirmed route counted as a failure")
		}
	}
}
