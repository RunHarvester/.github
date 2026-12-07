## RunHarvester Node

Open-source node apps for the RunHarvester network: share your connection safely from Windows, macOS, Android and
ESP32.

[RunHarvester](https://runharvester.com) runs web jobs: scraping, validated extraction, browser workflows. RunHarvester
Node lets those jobs reach websites through a connection you own: your computer, your phone or a small board at home.
The code that runs on your device is published here, so you can read exactly what it does with your connection.

| Repository | What it is | Get it |
| --- | --- | --- |
| [node-desktop](https://github.com/RunHarvester/node-desktop) | desktop app for Windows, macOS and Linux, and the `rh-node` CLI for servers | Microsoft Store, winget, [Releases](https://github.com/RunHarvester/node-desktop/releases/latest) |
| [node-mobile](https://github.com/RunHarvester/node-mobile) | Android app | [Google Play](https://play.google.com/store/apps/details?id=com.runharvester.node) |
| [node-esp32](https://github.com/RunHarvester/node-esp32) | firmware for ESP32-S3 boards (LilyGo T-Display-S3 / NerdMiner v2 hardware) | [Releases](https://github.com/RunHarvester/node-esp32/releases/latest) |
| [node-core](https://github.com/RunHarvester/node-core) | shared Rust core: tunnel protocol, node runtime, signed updates | used by all of the above |

**How it stays safe.** A node only dials out, over one encrypted tunnel; it never opens a port on your network. It
relays only web traffic to public addresses, never into your local network. It does not record which sites it carried.
You set speed, volume and schedule limits, and you can pause or stop at any time. Updates are signed, and the server
never trusts what a client reports: traffic is counted and access is checked on the server.

- Documentation: [docs.runharvester.com/node](https://docs.runharvester.com/node)
- Security reports: private vulnerability reporting in each repository, or security@runharvester.com
- Contributing: each repository has a `CONTRIBUTING.md`; commits are signed off under the DCO

Code: GPL-3.0-or-later (the protocol crate: Apache-2.0). "RunHarvester" and its logo are trademarks of Isentró Kft.
