# LinkPilot

[![CI](https://github.com/carloshendvpm/LinkPilot/actions/workflows/ci.yml/badge.svg)](https://github.com/carloshendvpm/LinkPilot/actions/workflows/ci.yml)
[![Latest release](https://img.shields.io/github/v/release/carloshendvpm/LinkPilot)](https://github.com/carloshendvpm/LinkPilot/releases/latest)
![macOS 14+](https://img.shields.io/badge/macOS-14%2B-blue)
[![MIT License](https://img.shields.io/badge/license-MIT-green)](LICENSE)

**A local Chrome profile router for macOS.** Set LinkPilot as your default browser and every link you click in Slack, Mail, the terminal or any other app opens in the right Chrome profile: work links in the work profile, personal links in the personal one. When no rule matches, it asks.

Native SwiftUI + AppKit, no third-party dependencies, no network access, no telemetry. Available in English and Brazilian Portuguese.

[Website](https://carloshendvpm.github.io/LinkPilot/) | [Leia em português](README.pt-BR.md)

## Features

- **Domain and path rules.** `github.com/acme-corp` → Work, `youtube.com` → Personal. The first enabled matching rule wins, and you reorder rules with the arrows.
- **Profile picker.** Unmatched links, or rules set to *Ask when opening*, show a picker. Keys 1–9 choose a profile, and *Always use this profile for this domain* turns the choice into a rule.
- **Live simulator.** Type an address to see which profile and which rule would handle it, without opening anything.
- **Terminal and URL scheme.** `linkpilot --profile 'Profile 1' https://…` or `linkpilot://open?url=…&profile=…` for scripts and tools that bypass the default browser.
- **Menu bar app.** Closing the window keeps routing active. *Open Copied Link…* reads the clipboard only when you ask.

## Install

1. Download `LinkPilot-<version>.zip` from the [latest release](https://github.com/carloshendvpm/LinkPilot/releases/latest), unzip it and move `LinkPilot.app` to `/Applications`.
2. Open it. The release is ad hoc signed but not notarized by Apple, so macOS blocks the first launch. Go to **System Settings → Privacy & Security** and click **Open Anyway**, or run:

   ```sh
   xattr -dr com.apple.quarantine /Applications/LinkPilot.app
   ```

   Each release lists the SHA-256 of the zip. Check it with `shasum -a 256 LinkPilot-<version>.zip`.
3. In **Profiles**, check that your Chrome profiles appear. If macOS blocks the read, click **Select Chrome Folder…** and pick `~/Library/Application Support/Google/Chrome`.
4. In **Routes**, add a rule and try it in the simulator.
5. Click **Set as Default** and confirm in macOS when you are ready.

To uninstall, choose another default browser in **System Settings → Desktop & Dock**, quit LinkPilot from the menu bar and delete the app. Your rules stay in `~/Library/Application Support/LinkPilot/`.

## How routing works

- A domain matches as a whole: `github.com` never matches `notgithub.com` or `github.com.evil.example`.
- **Include subdomains** is opt-in and respects label boundaries.
- Paths match by segment: `/acme` matches `/acme/repo`, not `/acme-extra`.
- `localhost` matches any port. `127.0.0.1` needs its own rule.
- If a rule points to a profile that no longer exists, LinkPilot shows the picker. It never silently picks a different account.
- For sites where you use several accounts (Gmail, Google Docs), create an *Ask when opening* rule. The domain alone cannot tell which account you meant.
- Internationalized domain names must be entered in their ASCII/punycode form. IPv6 hosts have no rules yet; they open through the picker.

## Terminal

The script needs Python 3 and works without making LinkPilot the default browser:

```sh
./scripts/linkpilot --ask 'https://example.com'
./scripts/linkpilot --profile 'Profile 1' 'https://github.com'
./scripts/linkpilot 'http://localhost:5173'          # follows your rules
```

Profile identifiers (`Default`, `Profile 1`, …) are shown in the **Profiles** tab and differ from the visible names. The script passes arguments straight to `open`, never through a shell. The underlying URL is `linkpilot://open?url=ENCODED_URL&profile=Profile%201`, with `ask=1` to force the picker. Other apps can call this URL too, but it never changes your rules.

## Privacy and security

- Reads only profile names and identifiers from Chrome's `Local State` and checks that the profile folders exist. It never opens cookies, saved passwords, history or keys.
- Stores rules in `~/Library/Application Support/LinkPilot/config.json` (directory `0700`, file `0600`). A corrupt file is preserved and saving is blocked until you fix it.
- Keeps no history of opened links and never stores query strings. Pending links live only in memory.
- Makes no network requests. Chrome loads the page.
- Accepts only `http`/`https` URLs without embedded credentials. `file:`, `javascript:`, shell commands and arbitrary profile paths are rejected. Profile IDs are validated before being passed to Chrome as a single argument, so a URL can never become a command-line flag.
- Local HTML files handed over by macOS's document-open flow go straight to Chrome. The browser declaration has to include them for LinkPilot to appear in the default-browser list.
- Does not modify Chrome data, install extensions, start at login or change the default browser by itself.
- Chrome profiles separate sessions. They do not isolate malware running as your user.

## Limitations

- macOS 14 or later, and the main Google Chrome install only. Chrome Beta, Canary and custom data directories are not discovered.
- LinkPilot routes links handed over by macOS. Clicks inside Chrome stay in Chrome, because there is no interception extension.
- Some tools launch a specific browser and ignore the default one. Use the terminal script for those.

## Build from source

Requires the Apple Command Line Tools with Swift 6 or later. Full Xcode is not needed, and nothing is downloaded.

```sh
./scripts/test.sh    # routing/security scenarios, CLI tests, translation check
./scripts/build.sh   # universal dist/LinkPilot.app, ad hoc signed
LINKPILOT_ARCHS=arm64 ./scripts/build.sh   # faster, single architecture
```

The test runner uses only Foundation, so it runs without XCTest. `scripts/check-localization.py` builds the app with the compiler's string extraction and fails if any user-facing string lacks a translation, if a translation is unused, or if format specifiers differ. After setting LinkPilot as the default browser, `swift scripts/check-default.swift /Applications/LinkPilot.app` confirms the HTTP and HTTPS handlers through Launch Services.

### Project layout

| Path | Contents |
| --- | --- |
| `Sources/LinkPilotCore` | URL validation, rules, routing decisions, profile discovery, persistence |
| `Sources/LinkPilot` | SwiftUI views, menu bar, Launch Services integration, Chrome launch |
| `Tests/LinkPilotCoreTests` | Executable routing and security scenarios |
| `Resources` | `Info.plist` (HTTP/HTTPS/`linkpilot` schemes) and translations |
| `scripts` | Build, test, bundle checks and the `linkpilot` CLI |

### Releasing

Update `CFBundleShortVersionString` and `CFBundleVersion` in `Resources/Info.plist`, add an entry to [CHANGELOG.md](CHANGELOG.md), then push a matching tag:

```sh
git tag v1.0.0 && git push origin v1.0.0
```

The release workflow tests the code, builds the universal app, checks that the tag matches the bundle version, and publishes the zip and its checksum to GitHub Releases.

## License

[MIT](LICENSE) © 2026 Carlos Henrique
