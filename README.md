# Scrolls for Homebrew

[Русский](README.ru.md) · [Formula](Formula/scrolls.rb) · [Scrolls](https://github.com/Raxta/scrolls)

[Scrolls](https://github.com/Raxta/scrolls) is a local task tracker and knowledge base for developers and AI agents. This tap builds [v0.1.0](https://github.com/Raxta/scrolls/releases/tag/v0.1.0) from source on Apple Silicon Macs and x86_64 Linux.

## Install

Use current Homebrew and Git. On macOS, install the Xcode Command Line Tools. Homebrew uses Go 1.27 or later and Node.js with npm to build Scrolls. The build downloads Go modules and npm packages.

Add the tap and review the formula, including the patch after `__END__`. The patch lets Homebrew manage the executable and gives Scrolls a separate profile. The [release signature](https://github.com/Raxta/scrolls/blob/v0.1.0/docs/release.md) covers the official ZIP archives only.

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

Supply two different random tokens at the hidden prompts. The private profile stores them in plain text. Keep the server on loopback. Anyone who can reach its HTTP port can read the data. If another service uses port 8080, use `scrolls start --listen 127.0.0.1:18081`. Follow [First ticket](https://github.com/Raxta/scrolls/blob/8a2d5f20b5a1abb975fbfcf2a50423a468ed8a53/docs/first-run.md) from step 2 with the address printed by `status`.

The Homebrew program starts the executable from its keg. It creates a private profile on first start, even if you already have a ZIP installation.

| System | Homebrew profile | Existing ZIP profile |
| --- | --- | --- |
| macOS | `~/Library/Application Support/Scrolls-Homebrew` | `~/Library/Application Support/Scrolls` |
| Linux | `~/.local/share/scrolls-homebrew` | `~/.local/share/scrolls` |

Homebrew leaves the ZIP profile and its `backups` directory alone. Use the original installed ZIP command by absolute path to access its data and rollback functions. Do not point both servers at the same data. The Homebrew build rejects `scrolls install`, `update`, `rollback` and `uninstall`.

## Upgrade or remove

Stop the server. Back up the whole profile, including hidden files, to a separate protected location. Check that the copy is complete. Homebrew does not back up your data or roll it back. Use the following commands for an upgrade.

```sh
scrolls stop
# Back up the stopped profile and verify the copy before continuing.
brew update
brew upgrade scrolls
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
