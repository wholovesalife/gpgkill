# gpgkill

list and reap orphan `gpg-agent` processes.

if you've ever opened a fresh shell, hit a `gpg --decrypt`, and gotten back
`gpg: agent_genkey failed: No such file or directory`, you've met the bug
this script papers over. `gpg-agent` instances accumulate. each one binds
sockets under whatever `GNUPGHOME` it was started with. when the homedir
disagrees with what the new shell expects, the new agent can't bind, and
gpg silently falls back to "broken".

`gpgkill` enumerates the agents you own, says which `GNUPGHOME` each one
serves, and lets you reap the ones that are no longer the current one.

## install

it's a single bash script. drop it on your `$PATH`:

```bash
curl -fsSL https://raw.githubusercontent.com/wholovesalife/gpgkill/main/gpgkill \
  -o ~/.local/bin/gpgkill
chmod +x ~/.local/bin/gpgkill
```

dependencies: `bash`, `ps`, `awk`, `sed`. that's it. tested on macOS 14+ and
Ubuntu 22.04+.

## use

```text
$ gpgkill
PID      STARTED                    MATCH    GNUPGHOME
4421     Sun May  4 09:12:33 2026   orphan   /Users/me/work/proj-a/.gnupg
4523     Sun May  4 11:01:08 2026   orphan   /Users/me/work/proj-b/.gnupg
9921     Mon May  5 08:30:14 2026   current  /Users/me/.gnupg
```

```text
$ gpgkill --orphans --dry-run
would kill 4421
would kill 4523
```

```text
$ gpgkill --orphans
killed 4421
killed 4523
```

if a TERM doesn't take after 0.5s, `gpgkill` follows up with KILL.

## flags

| flag             | what it does                                                  |
| ---------------- | ------------------------------------------------------------- |
| (none)           | list all `gpg-agent` processes you own                        |
| `--orphans`, `-o`| kill agents whose `GNUPGHOME` is not the current one          |
| `--all`, `-a`    | kill every `gpg-agent` you own                                |
| `--dry-run`, `-n`| print what would be killed; send no signals                   |
| `--quiet`, `-q`  | suppress per-pid output                                       |
| `--help`, `-h`   | print help                                                    |
| `--version`, `-V`| print version                                                 |

## how it figures out `GNUPGHOME` per pid

three strategies, tried in order:

1. parse `--homedir` out of the agent's argv
2. on linux, read `/proc/PID/environ` and grep for `GNUPGHOME=`
3. on macOS, `ps -E` exposes the environment; same grep

if all three fail, the row is marked `unknown` and `--orphans` leaves it
alone. `--all` will still kill it.

## exit codes

| code | meaning                                                            |
| ---- | ------------------------------------------------------------------ |
| 0    | success (listed, killed, or nothing-to-kill in `--orphans`)        |
| 1    | no `gpg-agent` processes found                                     |
| 2    | bad arguments                                                      |

## why a script and not `pkill gpg-agent`

`pkill gpg-agent` is the brute version: it doesn't care which homedir you
care about, so it kills the agent serving your active shell along with the
stale ones. you log into another terminal, hit `gpg --decrypt`, and the
agent prompt appears again as if it'd been restarted from cold. that's
fine, but you also lost any cached passphrase.

`gpgkill --orphans` keeps the agent matching your current `GNUPGHOME`
alive, so the cached passphrase survives.

## tests

```bash
tests/smoke.sh
```

verifies the help, version, bad-arg, and dry-run paths. skips the
real-kill paths in environments where a `gpg-agent` is actually running,
so it's safe to run on a working developer machine.

## license

MIT.
