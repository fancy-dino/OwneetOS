// SPDX-License-Identifier: GPL-3.0-or-later

package webpad

import (
	"context"
	"io"
	"log/slog"
	"testing"
	"time"

	"github.com/fancy-dino/OwneetOS/daemon/internal/events"
	"github.com/fancy-dino/OwneetOS/daemon/internal/pointer"
)

// fakePads hands the test the channel of each reading, and tells it when a reading stops.
type fakePads struct {
	started chan chan<- pointer.Input
	stopped chan struct{}
}

func (f *fakePads) read(in chan<- pointer.Input, stop <-chan struct{}) {
	f.started <- in
	<-stop
	f.stopped <- struct{}{}
}

func setup(t *testing.T) (*events.Broker, *fakePads, <-chan events.Event) {
	t.Helper()
	b := events.NewBroker()
	f := &fakePads{started: make(chan chan<- pointer.Input, 4), stopped: make(chan struct{}, 4)}
	m := &Manager{Broker: b, Log: slog.New(slog.NewTextHandler(io.Discard, nil)), Pads: f.read, Every: time.Millisecond}
	ctx, cancel := context.WithCancel(context.Background())
	t.Cleanup(cancel)
	evs, done := b.Subscribe(64)
	t.Cleanup(done)
	go m.Run(ctx)
	for b.Subscribers() < 2 {
		time.Sleep(time.Millisecond)
	}
	return b, f, evs
}

func nextPad(t *testing.T, evs <-chan events.Event) State {
	t.Helper()
	timeout := time.After(2 * time.Second)
	for {
		select {
		case ev := <-evs:
			if ev.Type == "webapp.pad" {
				return ev.Data.(State)
			}
		case <-timeout:
			t.Fatal("no webapp.pad")
		}
	}
}

func TestReadOnlyWhileAWebAppIsOnScreen(t *testing.T) {
	b, f, evs := setup(t)
	b.Publish("focus.changed", map[string]string{"focus": "steam"})
	b.Publish("focus.changed", map[string]string{"focus": "web:youtube"})
	var in chan<- pointer.Input
	select {
	case in = <-f.started:
	case <-time.After(2 * time.Second):
		t.Fatal("controllers not read for the web app")
	}
	if st := nextPad(t, evs); len(st.Buttons) != 16 || len(st.Axes) != 4 || st.Buttons[0] != 0 {
		t.Fatalf("first state %+v", st)
	}
	in <- pointer.Input{Control: "a", Value: 1}
	in <- pointer.Input{Control: "lefttrigger", Value: 0.42}
	in <- pointer.Input{Control: "righty", Value: -0.5}
	in <- pointer.Input{Control: "guide", Value: 1} // never passed on
	st := nextPad(t, evs)
	for st.Axes[3] == 0 {
		st = nextPad(t, evs)
	}
	if st.Buttons[0] != 1 || st.Buttons[6] != 0.42 || st.Axes[3] != -0.5 {
		t.Fatalf("state %+v", st)
	}
	b.Publish("focus.changed", map[string]string{"focus": "home"})
	select {
	case <-f.stopped:
	case <-time.After(2 * time.Second):
		t.Fatal("still read on the home screen")
	}
}

func TestNotReadWhileThePointerIsOn(t *testing.T) {
	b, f, _ := setup(t)
	b.Publish("focus.changed", map[string]string{"focus": "web:youtube"})
	<-f.started
	b.Publish("pointer.changed", pointer.Status{On: true, App: "web:youtube"})
	select {
	case <-f.stopped:
	case <-time.After(2 * time.Second):
		t.Fatal("read while the pointer is on")
	}
	b.Publish("pointer.changed", pointer.Status{On: false, Reason: "user"})
	select {
	case <-f.started:
	case <-time.After(2 * time.Second):
		t.Fatal("not read again once the pointer is off")
	}
}
