# <img src="assets/icon/icon.png" width="30" height="30" alt="Logo"> Saber PDF

Saber PDF is an unofficial fork of [Saber](https://github.com/saber-notes/saber),
the open-source handwriting notes app, focused on working with PDFs.

## What's different

- **PDF table of contents**: notes with an imported PDF get a table of contents
  button in the top bar. Tap an entry to jump to that page.
- **Clickable PDF links**: internal links jump to the right page, and
  `http`, `https` and `mailto` links open in your browser.
  Other link types (like `file:`) are ignored.
- **No telemetry**: error reporting (Sentry) is removed, along with the
  consent prompt on first launch.
- **Installs beside official Saber**: it has its own app id
  (`com.bonorca.saberpdf` on Android) and its own settings on Windows.

A link is followed only by a tap that doesn't draw:
a finger tap with finger drawing turned off, a tap with the select tool,
or any tap in read-only mode. Writing with a pen never follows links.

## Download

Get the Android APK or the Windows zip from [Releases](https://github.com/bonorca/saber-pdf/releases).
On Windows, unzip the whole folder and run `saber_pdf.exe`.

## Sync

Sync works exactly like Saber: log in to the official Saber Nextcloud server
or any other Nextcloud server, with the same end-to-end encryption.
Notes are compatible both ways with official Saber.

Don't edit the same note in Saber and Saber PDF at the same time:
sync keeps whichever file is newer and never merges them.

## Staying up to date

A weekly GitHub Action merges the latest official Saber changes into this fork
and opens an issue if a merge needs manual attention.

## Build from source

Requirements: Git, the Rust toolchain, Visual Studio Build Tools with the C++ ATL component
(for Windows), and the Android SDK (for Android).
Flutter is pinned as a submodule, so use that copy.

```sh
git clone --recurse-submodules https://github.com/bonorca/saber-pdf.git
cd saber-pdf
./submodules/flutter/bin/flutter build windows --release
./submodules/flutter/bin/flutter build apk --release --android-project-arg=kotlin.incremental=false
```

On Windows, building needs Developer Mode turned on (for symlinks).
`kotlin.incremental=false` avoids a Kotlin cache error when the project and the
Pub cache are on different drives.

## License

Saber PDF is licensed under the [GNU GPL v3](LICENSE.md), like Saber.
Saber is created by Adil Hanney and its contributors.
