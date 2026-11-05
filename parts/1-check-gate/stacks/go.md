# Check gate — Go

Hypothetical example for a Go project. Adapt the commands to its own tools.

## Add `Makefile`

```make
.PHONY: check fix

check:
	test -z "$$(gofmt -l .)" || (gofmt -l . && exit 1)
	go vet ./...
	go test ./...

fix:
	gofmt -w .
```

`gofmt -l` lists badly formatted files and exits 0 either way, which is useless as a
gate. The `test -z` wrapper turns a non-empty list into a failure, and the `||`
branch prints the list first so the failure says which files.

Note the doubled `$$` — make eats single dollars.

## Adding staticcheck

`go vet` is deliberately conservative. For real lint:

    go install honnef.co/go/tools/cmd/staticcheck@latest

```make
check:
	test -z "$$(gofmt -l .)" || (gofmt -l . && exit 1)
	go vet ./...
	staticcheck ./...
	go test ./...
```

Pin the version in `tools.go` if you care about reproducibility across machines.

## Race detector

Worth it on anything concurrent, and it is most of what Go is for:

```make
	go test -race ./...
```

It is several times slower. If that pushes the gate past a minute, keep `go test
./...` in `check` and put `-race` in a separate `check-slow`, then say in part 4
which one gates a push.

## Verify it

    make check            # should pass
    # add an unused import to any file, then:
    make check            # should now fail
