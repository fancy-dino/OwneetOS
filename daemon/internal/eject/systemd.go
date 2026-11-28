// SPDX-License-Identifier: GPL-3.0-or-later

package eject

import (
	"errors"
	"sync"
	"time"

	"github.com/godbus/dbus/v5"
)

const (
	manager    = "org.freedesktop.systemd1.Manager"
	jobRemoved = manager + ".JobRemoved"
)

// ErrTimeout: the unit did not end within the limit.
var ErrTimeout = errors.New("the unit did not end in time")

// SystemdRunner starts units on the system bus and waits for systemd's JobRemoved signal of their
// start job (polkit decides whether the console user may start them).
type SystemdRunner struct {
	conn  *dbus.Conn
	limit time.Duration
	mu    sync.Mutex // one unit at a time
}

// NewSystemdRunner connects to the system bus; limit is the longest wait for a unit's end.
func NewSystemdRunner(limit time.Duration) (*SystemdRunner, error) {
	conn, err := dbus.ConnectSystemBus()
	if err != nil {
		return nil, err
	}
	if err := conn.AddMatchSignal(dbus.WithMatchInterface(manager), dbus.WithMatchMember("JobRemoved")); err != nil {
		conn.Close()
		return nil, err
	}
	// systemd sends its job signals only to the clients that asked for them
	if err := conn.Object("org.freedesktop.systemd1", "/org/freedesktop/systemd1").Call(manager+".Subscribe", 0).Err; err != nil {
		conn.Close()
		return nil, err
	}
	return &SystemdRunner{conn: conn, limit: limit}, nil
}

// Close disconnects from the bus.
func (r *SystemdRunner) Close() { r.conn.Close() }

// Run starts unit and returns its start job's result ("done", "failed", ...).
func (r *SystemdRunner) Run(unit string) (string, error) {
	r.mu.Lock()
	defer r.mu.Unlock()
	// listening before the start: the job may end before StartUnit's reply arrives
	signals := make(chan *dbus.Signal, 64)
	r.conn.Signal(signals)
	defer r.conn.RemoveSignal(signals)
	var job dbus.ObjectPath
	if err := r.conn.Object("org.freedesktop.systemd1", "/org/freedesktop/systemd1").
		Call(manager+".StartUnit", 0, unit, "replace").Store(&job); err != nil {
		return "", err
	}
	limit := time.NewTimer(r.limit)
	defer limit.Stop()
	for {
		select {
		case s, ok := <-signals:
			if !ok {
				return "", errors.New("the system bus went away")
			}
			if s.Name != jobRemoved || len(s.Body) != 4 {
				continue
			}
			if path, _ := s.Body[1].(dbus.ObjectPath); path == job {
				result, _ := s.Body[3].(string)
				return result, nil
			}
		case <-limit.C:
			return "", ErrTimeout
		}
	}
}
