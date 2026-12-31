# Scrolls for Homebrew

[Русский](README.ru.md) · [Formula](Formula/scrolls.rb) · [Scrolls](https://github.com/Raxta/scrolls)

[Scrolls](https://github.com/Raxta/scrolls) is a local task tracker and knowledge base for developers and AI agents. This tap builds [v0.1.2](https://github.com/Raxta/scrolls/releases/tag/v0.1.2) from source on Apple Silicon Macs and x86_64 Linux.

## Install

Use current Homebrew and Git. On macOS, install the Xcode Command Line Tools. Homebrew uses Go 1.27 or later and Node.js with npm to build Scrolls. The build downloads Go modules and npm packages.

Add the tap and review the formula. It builds the pinned Scrolls sources without a patch. The [release signature](https://github.com/Raxta/scrolls/blob/d4aa474386369b092efeadd4990477bf0b562dff/docs/release.md) covers the official ZIP archives only.

```sh
brew tap raxta/scrolls
cat "$(brew --repository raxta/scrolls)/Formula/scrolls.rb"
```

If you approve the formula, [trust just this formula](https://docs.brew.sh/Tap-Trust), then install and test it.

```sh
brew trust --formula raxta/scrolls/scrolls
brew install --build-from-source raxta/scrolls/scrolls
brew test raxta/scrolls/scrolls
scrolls --version
```

## Start Scrolls

```sh
scrolls start
scrolls status
```

Supply two different random tokens at the hidden prompts. The private profile stores them in plain text. Keep the server on loopback. Anyone who can reach its HTTP port can read the data. If another service uses port 8080, use `scrolls start --listen 127.0.0.1:18081`. Follow [First ticket](https://github.com/Raxta/scrolls/blob/d4aa474386369b092efeadd4990477bf0b562dff/docs/first-run.md) from step 2 with the address printed by `status`.

Homebrew links `bin/scrolls` to `libexec/scrolls`. Keep the `scrolls.package` file beside the executable so Scrolls uses the Homebrew profile. The first `scrolls start` creates that profile or reuses your existing Homebrew profile, including data, settings, saved tokens and backups.

| System | Homebrew profile | Existing ZIP profile |
| --- | --- | --- |
| macOS | `~/Library/Application Support/Scrolls-Homebrew` | `~/Library/Application Support/Scrolls` |
| Linux | `~/.local/share/scrolls-homebrew` | `~/.local/share/scrolls` |

Homebrew leaves the ZIP profile and its `backups` directory alone. Use the original installed ZIP command by absolute path to access its data and rollback functions. Do not point both servers at the same data. The Homebrew build rejects `scrolls install`, `update`, `update --check`, `rollback` and `uninstall`.

## Upgrade or remove

Stop Scrolls for each user before you upgrade or remove it. Back up each profile, including hidden files, to a separate protected location. Check that each copy is complete. Homebrew does not back up your data or roll it back. Use the following commands for an upgrade.

```sh
scrolls stop
# Back up the stopped profile and verify the copy before continuing.
brew update
brew upgrade --build-from-source raxta/scrolls/scrolls
scrolls --version
scrolls start
scrolls status
```

To remove the program, run `scrolls stop`, verify a backup, then run `brew uninstall scrolls`. The profile stays on disk. Reinstalling with Homebrew reuses it. To retire the tap, run `brew untrust --formula raxta/scrolls/scrolls` and `brew untap raxta/scrolls`.

## Read a backup

The profile records the identity of the `data` directory. Replacing it with a copy changes that identity, even at the same path. Scrolls will refuse to start. Leave the profile and the backup intact.

Make a separate, private working copy of the backup's entire `data` directory. Set `DATA` to the absolute path of this working copy and check that it contains the expected projects. Use the Scrolls version that wrote the data.

```sh
scrolls validate --data-dir "${DATA:?}" &&
  SCROLLS_HARNESS_TOKEN=$(openssl rand -hex 32) SCROLLS_AGENT_TOKEN=$(openssl rand -hex 32) \
  scrolls serve --data-dir "$DATA" --listen 127.0.0.1:18080
```

Open `http://127.0.0.1:18080` only after validation and startup succeed. The server can write to the working copy. Press Ctrl+C to stop it.
