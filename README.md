# TransShift

TransShift is a native client for managing a remote [Transmission](https://transmissionbt.com/) server from an iPhone, iPad, or Mac. Add a server by its RPC address, then manage its torrents, files, trackers, and transfer limits.

## Features

- Save multiple Transmission servers with separate connection settings, HTTP or HTTPS, and optional authentication.
- Add torrents from `.torrent` files, magnet links, or torrent URLs.
- Browse torrents by status and see progress, transfer rates, and available disk space.
- Start, pause, verify, or remove torrents. Browse their files, choose what to download, and set file priorities.
- View peers, trackers, and piece availability. Copy magnet links and edit tracker lists.
- Set global and per-torrent speed limits, and schedule alternative speed limits.
- Use the app in English or Russian.

## Interface

On iPad and Mac, use the sidebar to select a server or torrent category. The main pane shows the torrent list, torrent details, and forms for adding or editing a server. On iPhone and in compact layouts, these screens open one at a time.

The app follows the system’s light or dark appearance. On iOS and iPadOS 26 and later, supported navigation controls and the sidebar use UIKit’s Liquid Glass styling.

## Screenshots

Mac Catalyst in dark mode with sample data.

**Torrent list and category sidebar**

![TransShift torrent list with transfer rates and status categories](docs/screenshots/torrent-list.png)

**Server setup**

![Add server form in the main pane with the server list on the left](docs/screenshots/server-setup.png)

## Build and run

The project builds with **Xcode 27.2** and targets **iOS and iPadOS 15 or later**. It also supports **Mac Catalyst** and can run on Apple silicon in Xcode using **My Mac (Designed for iPad)**.

1. Open `TransmissionRPCClient.xcodeproj` in Xcode.
2. Choose the `TransmissionRPCClient` scheme and a run destination.
3. If your destination requires signing, select your development team in **Signing & Capabilities**. Set a bundle identifier available to that team if needed.
4. Click **Run**.

For an unsigned compile check from the repository root:

```sh
xcodebuild -project TransmissionRPCClient.xcodeproj \
  -scheme TransmissionRPCClient \
  -destination 'generic/platform=iOS' \
  CODE_SIGNING_ALLOWED=NO build
```

## Connect to a server

1. Enable RPC on your Transmission server and make sure your device can reach it.
2. In TransShift, open the server list and tap **+**.
3. Enter the host name or IP address, port, and RPC path. A typical configuration uses port `9091` and path `/transmission/rpc`.
4. Enable **SSL** if your RPC endpoint uses HTTPS. Enter the RPC username and password if the server requires them, then tap **Add**.
