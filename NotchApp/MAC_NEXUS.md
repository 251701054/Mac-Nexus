# Mac Nexus integration

Modified December 2, 2026 from the upstream revision recorded in the root README. Upstream authorship and third-party notices are retained. Changes cover app and helper identity, package linkage, Nexus navigation, keyboard input, Settings model injection and window restoration. The upstream Xcode project is the desktop entry point. The previous standalone notch lifecycle is excluded from startup.

<<<<<<< HEAD
The project contains both the upstream file shelf and the existing Nexus module shelf. Existing references can still be accessed through Nexus → Shelf. Live synchronization between the two shelves and migration between sandbox containers require further work. The upstream notification channel defaults to disabled. Browser native messaging requires validation inside the new sandboxed host.

The upstream source contains private MediaRemote, SkyLight and hardware integrations. This combined target needs an API audit before it meets the existing public-API distribution requirement. Signing, interactive gestures, camera consent, multi-display input, Settings close/reopen and signed extension pairing require verification in full Xcode on a Mac.
=======
The project contains both the upstream file shelf and the existing Nexus module shelf. Files → To Shelf adds to the host shelf. Existing Nexus references remain accessible through Nexus → Files → Share. Legacy reference migration between sandbox containers still requires verification. The upstream notification channel defaults to disabled. Browser native messaging requires validation inside the new sandboxed host.

The host uses an AppKit panel and hides it while the screen is locked. The private MediaRemote adapter and SkyLight path have been removed from the app target. Hardware metrics still need a public-API review before distribution. Signing, interactive gestures, camera consent, multi-display input, Settings close/reopen and signed extension pairing require verification in full Xcode on a Mac.
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
