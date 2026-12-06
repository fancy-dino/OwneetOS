// SPDX-License-Identifier: GPL-3.0-or-later

// Package webpad gives the web apps' extension the controller ([[extension-design]] "Input",
// [[architecture-stack]], owner 2026-12-07): while a web app is on screen and the pointer is off,
// owneetd reads the controllers (without a grab, as for the pointer) and publishes their state in
// the Gamepad API's standard layout ("webapp.pad"), which owneet-bridge passes to the extension.
// Brave's own Gamepad API gave the page no Nintendo Switch Pro Controller over Bluetooth (NiPoGi,
// 2026-12-06, [[open-items]] 60). Guide is never passed on ([[guide-button]]); while the pointer is
// on, the controller is the pointer's only (one meaning per button, [[controller-input-map]]).
package webpad

import (
	"context"
	"log/slog"
	"math"
	"strings"
	"time"

	"github.com/fancy-dino/OwneetOS/daemon/internal/events"
	"github.com/fancy-dino/OwneetOS/daemon/internal/pointer"
)

// Buttons are the standard layout's buttons 0-15 by their SDL names (16, Guide, is left out).
var Buttons = []string{"a", "b", "x", "y", "leftshoulder", "rightshoulder", "lefttrigger", "righttrigger",
	"back", "start", "leftstick", "rightstick", "dpup", "dpdown", "dpleft", "dpright"}

// Axes are the standard layout's axes 0-3: the left stick, then the right one.
var Axes = []string{"leftx", "lefty", "rightx", "righty"}

// Controls are every control read.
var Controls = append(append([]string{}, Buttons...), Axes...)

// State is the "webapp.pad" event: the buttons' values 0…1 (a trigger in between) and the axes
// -1…1, in the standard layout's order. With several controllers, each control has the value of
// its last change, whichever controller made it.
type State struct {
	Buttons []float64 `json:"buttons"`
	Axes    []float64 `json:"axes"`
}

// Every is how often the state is sent at most: one screen frame.
const Every = 16 * time.Millisecond

// Manager publishes the state while a web app is on screen.
type Manager struct {
	Broker *events.Broker
	Log    *slog.Logger
	// Pads reads the controllers' Controls into in until stop is closed (pointer.ReadControls)
	Pads  func(in chan<- pointer.Input, stop <-chan struct{})
	Every time.Duration // tests; Every by default
}

// index: where a control goes in the state (axis: true for an axis), ok false if not read.
func index(control string) (i int, axis, ok bool) {
	for i, c := range Buttons {
		if c == control {
			return i, false, true
		}
	}
	for i, c := range Axes {
		if c == control {
			return i, true, true
		}
	}
	return 0, false, false
}

func released() State {
	return State{Buttons: make([]float64, len(Buttons)), Axes: make([]float64, len(Axes))}
}

func (s State) copy() State {
	return State{Buttons: append([]float64{}, s.Buttons...), Axes: append([]float64{}, s.Axes...)}
}

// Run follows what is on screen and the pointer until ctx ends.
func (m *Manager) Run(ctx context.Context) {
	every := m.Every
	if every == 0 {
		every = Every
	}
	evs, done := m.Broker.Subscribe(64)
	defer done()
	var (
		webApp, pointerOn bool
		stop              chan struct{}
		in                chan pointer.Input // nil while nothing is read
		state             State
		flush             <-chan time.Time // a state to send, at the next frame
	)
	follow := func() {
		want := webApp && !pointerOn
		switch {
		case want && stop == nil:
			// buttons held when the web app came back (A on "Resume") count once let go and
			// pressed again: the state starts released, and only changes come
			stop, in, state = make(chan struct{}), make(chan pointer.Input, 64), released()
			go m.Pads(in, stop)
			m.Broker.Publish("webapp.pad", state.copy())
			m.Log.Debug("the web app's controller: read")
		case !want && stop != nil:
			close(stop)
			stop, in, flush = nil, nil, nil
			// nothing left held in the page (a direction would repeat): the pointer on, or the
			// home screen in front of a page that keeps its focus (cage)
			m.Broker.Publish("webapp.pad", released())
			m.Log.Debug("the web app's controller: not read")
		}
	}
	defer func() {
		if stop != nil {
			close(stop)
		}
	}()
	for {
		select {
		case <-ctx.Done():
			return
		case ev, ok := <-evs:
			if !ok {
				return
			}
			switch ev.Type {
			case "focus.changed":
				if d, ok := ev.Data.(map[string]string); ok {
					webApp = strings.HasPrefix(d["focus"], "web:")
				}
			case "pointer.changed":
				if st, ok := ev.Data.(pointer.Status); ok {
					pointerOn = st.On
				}
			default:
				continue
			}
			follow()
		case input := <-in:
			i, axis, ok := index(input.Control)
			if !ok {
				continue
			}
			v := math.Round(input.Value*100) / 100 // a stick's noise is not a change
			if axis {
				if state.Axes[i] == v {
					continue
				}
				state.Axes[i] = v
			} else {
				if state.Buttons[i] == v {
					continue
				}
				state.Buttons[i] = v
			}
			if flush == nil {
				flush = time.After(every)
			}
		case <-flush:
			flush = nil
			m.Broker.Publish("webapp.pad", state.copy())
		}
	}
}
