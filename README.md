# Mac Nexus

The desktop app uses the Not Boring Notch Xcode target. Its Home, Shelf, Launcher, Inbox, Stats, gesture handling and Settings window come from that project. The Nexus tab hosts the Mac Nexus modules, and Settings → Mac Nexus provides provider, camera, browser, permission and power controls.

Open `NotchApp/NotBoringNotch.xcodeproj` in full Xcode with a macOS 26 SDK. Select the NotBoringNotch scheme and My Mac, then run. The deployment target is macOS 15. To package a local release run `./Scripts/build-app.sh`. A successful build replaces `dist/Mac Nexus.app`. Existing bundles from earlier builds still contain the earlier UI until rebuilt.

The root Swift package supplies the MacNexusModules library and module tests. The previous standalone entry point is excluded. The source snapshot is AllenReder/not-boring-notch commit 470a12055a91da48fc0c311bfab1a91bb358348b. See [upstream](https://github.com/AllenReder/not-boring-notch/tree/470a12055a91da48fc0c311bfab1a91bb358348b), [GPLv3](NotchApp/LICENSE), [third-party notices](NotchApp/THIRD_PARTY_LICENSES) and [integration notes](NotchApp/MAC_NEXUS.md).
