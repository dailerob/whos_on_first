# Setting up the 128 GB machine

Lean and Rocq were checked on the Windows laptop. Bend and Rattle need Linux,
and the Rattle compiler takes 32 GiB of RAM to build, so they're done on the
128 GB machine. This is everything that machine needs.

## 0. Requirements

| Need | Why |
|---|---|
| **x86-64 Linux with AVX2** | Rattle targets x86-64 Linux only. Check with `grep -m1 -o avx2 /proc/cpuinfo`. |
| **32 GiB RAM** for the Rattle bootstrap (16 GiB afterwards) | 128 GB is plenty. |
| **~40 GB free disk** | Rattle repo + build (~10 GB), Bazel cache, Rust toolchains, Mathlib-free Lean, Rocq. |
| **4–6 hours** | the one-time Rattle bootstrap, on 12 cores. More cores help. |
| Network access | Cargo, Bazel and the installers download things. |

**If the machine runs Windows**, use WSL2 with Ubuntu, and give it the memory
first. By default WSL2 gets only half the RAM. In `%UserProfile%\.wslconfig`:

```ini
[wsl2]
memory=96GB
processors=16      # or however many cores you have
swap=16GB
```

Then `wsl --shutdown`, and do everything below **inside** WSL, on the Linux
file system (`~/...`, not `/mnt/c/...`, which is very slow for builds).

## 1. Base packages (Ubuntu/Debian)

```sh
sudo apt update
sudo apt install -y build-essential clang git curl unzip zstd tmux python3 pkg-config
```

## 2. This repository

```sh
git clone <this repo's URL> ~/whos_on_first
```

## 3. Lean and Rocq (to recheck everything in one place)

```sh
curl https://elan.lean-lang.org/elan-init.sh -sSf | sh -s -- -y --default-toolchain none
source ~/.elan/env
(cd ~/whos_on_first/lean && lake build)     # fetches Lean 4.37.1 from lean-toolchain

sudo apt install -y opam
opam init -y --bare && opam switch create rocq 5.2.1 -y && eval $(opam env --switch=rocq)
opam install -y rocq-prover                 # Rocq 9.x
(cd ~/whos_on_first/rocq && coqc -Q . WhosOnFirst WhosOnFirst.v)
```

## 4. Bend

```sh
curl -fsSL https://bend-lang.com/install.sh | sh
bend --help && bend guide | head
```

`bend PROOF.bend --verdict` builds the BendTT kernel's CLI once with
Lean v4.34.0, which elan (step 3) fetches on its own. For working examples,
clone the source too: `git clone https://github.com/HigherOrderCO/Bend ~/Bend`
(see `tests/`, `demos/` and `guide/GUIDE.md`).

## 5. Rattle

```sh
# Rust (AnTT is built with Cargo; rust-toolchain.toml pins the nightly)
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y
source ~/.cargo/env

# Bazelisk, installed as `bazel`
sudo curl -L -o /usr/local/bin/bazel \
  https://github.com/bazelbuild/bazelisk/releases/latest/download/bazelisk-linux-amd64
sudo chmod +x /usr/local/bin/bazel

# The repo (large: ~59,000 files)
git clone --depth 1 https://github.com/anthropics/rattle ~/rattle

# Bootstrap the compiler: 4-6 hours, 32 GiB. Run it in tmux so it survives disconnects.
cd ~/rattle/antt && rustup target add x86_64-unknown-linux-musl
cd ~/rattle/rattle
tmux new -s rattle './bootstrap.sh 2>&1 | tee bootstrap.log'
```

It can be silent for an hour, and it prints a harmless note that some
functions aren't compiled. When it finishes, `~/rattle/rattle/build/rattle` exists.
Then confirm the toolchain works:

```sh
cd ~/rattle/rattle
echo hello | bazel run //tests/programs/cat    # proves and runs a small program
```

The first build checks the logic and the standard library (~5 minutes on 12 cores).

AnTT alone (no Rattle) builds in ~15 minutes and 9 GiB, and is enough to
start on the AnTT half while the bootstrap runs:

```sh
cd ~/rattle/antt && cargo build --release -p antt -p antt-core
```

## 6. Check everything

```sh
cd ~/whos_on_first && bash tools/check.sh
```

## Handing over to Claude Code on that machine

Open a Claude Code session on that machine in `~/whos_on_first`, and point it at
[`BRIEF.md`](../BRIEF.md). Tell it to read `~/rattle/skills/rattle/SKILL.md`
and `~/rattle/skills/antt/SKILL.md` before writing any Rattle or AnTT, and to run
`bend guide` before writing Bend.
