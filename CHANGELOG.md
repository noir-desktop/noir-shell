# Changelog

All notable changes to this project will be documented in this file.

This project adheres to [Keep a Changelog](https://keepachangelog.com/en/1.0.0/) and follows [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

---

## [0.32.1](https://github.com/noir-desktop/noir-shell/compare/v0.32.0...v0.32.1) (2026-12-28)


### Bug Fixes

* **bars:** refresh the input region instead of remapping when a fullscreen window leaves ([10dca06](https://github.com/noir-desktop/noir-shell/commit/10dca066ee1c3cd24bbfee72bb0f0ca2a5e9f273))

## [0.32.0](https://github.com/noir-desktop/noir-shell/compare/v0.31.2...v0.32.0) (2026-12-27)


### Features

* **bars:** auto-hide visible bars only on the monitor and workspace in fullscreen ([3c8865e](https://github.com/noir-desktop/noir-shell/commit/3c8865efa3d7c399dac30a71d1ea47968e8fca27))


### Bug Fixes

* **bars:** skip the surface remap when a fullscreen window only changed workspace ([b2df0db](https://github.com/noir-desktop/noir-shell/commit/b2df0dba92efe717c4ce245f99b0a080da6f876e))

## [0.31.2](https://github.com/noir-desktop/noir-shell/compare/v0.31.1...v0.31.2) (2026-12-26)


### Bug Fixes

* **bars:** ignore the closing window and re-read fullscreen state while one is open ([89bf434](https://github.com/noir-desktop/noir-shell/commit/89bf4343df354e19c0bf4f5317c4d1234dd2a30e))
* **bars:** remap the bar surface when a fullscreen window leaves its output ([4b0ac44](https://github.com/noir-desktop/noir-shell/commit/4b0ac44bddf526beaa858fc46ffd2e07b6bbdc7a))

## [0.31.1](https://github.com/noir-desktop/noir-shell/compare/v0.31.0...v0.31.1) (2026-12-25)


### Bug Fixes

* **compat:** restart noir-compat serve when it exits ([9fa632b](https://github.com/noir-desktop/noir-shell/commit/9fa632bf1de44be3d89fcbc990f69ffbe2ae8b84))

## [0.31.0](https://github.com/noir-desktop/noir-shell/compare/v0.30.0...v0.31.0) (2026-12-24)


### Features

* **session:** open the session menu as a centered card with large horizontal tiles and an elastic entry ([7abee38](https://github.com/noir-desktop/noir-shell/commit/7abee38de37bb1672f0f7cd250f54a00836557c8))

## [0.30.0](https://github.com/noir-desktop/noir-shell/compare/v0.29.0...v0.30.0) (2026-12-24)


### Features

* **bar:** add item board logic for moves, hide and keyboard steps ([0c03e79](https://github.com/noir-desktop/noir-shell/commit/0c03e7934fd7fec701367005896e2bf2d15566c5))
* **bar:** draw bars from per-edge visibility modes on chosen monitors ([8817f12](https://github.com/noir-desktop/noir-shell/commit/8817f127ba7fae8023df7369445edbd006c28b87))
* **bar:** elastic auto-hide reveal with frame-radius joins to the visible bars ([680f630](https://github.com/noir-desktop/noir-shell/commit/680f63007c8f875d9feecba1da8862e9f773a55f))
* **bar:** read per-edge visibility modes, monitor list and per-edge items ([6c91b31](https://github.com/noir-desktop/noir-shell/commit/6c91b31ccdf7b11b71dc16cc2d307abd1001a80b))
* **bar:** slide auto-hide bars from the screen edge, hide on fullscreen ([ce4e822](https://github.com/noir-desktop/noir-shell/commit/ce4e822a38fb85e4c403943a8d2eb567e3175a55))
* **compat:** read workspaces and outputs from noir-compat serve ([6b7aa54](https://github.com/noir-desktop/noir-shell/commit/6b7aa54b1325f3dcff6742f7dc004a587da0526b))
* **notifications:** collapse all groups when multiple categories exist ([e652873](https://github.com/noir-desktop/noir-shell/commit/e652873aa1ddba34da49bcfa4897b029c7a89f7d))
* **settings:** add bars and monitors cards to the Bar page ([f1d1602](https://github.com/noir-desktop/noir-shell/commit/f1d16020791e781a06aad05b4f30b2f4296f8066))
* **settings:** add the item board with drag, keyboard and reset ([91e4940](https://github.com/noir-desktop/noir-shell/commit/91e494053c4f3455636e59f1ef0e087c107bb533))
* **settings:** collapse the navigation to an icon rail ([3ba0974](https://github.com/noir-desktop/noir-shell/commit/3ba0974c900d722586e8c781496f629b45da3d65))
* **settings:** draw the board strips with the bar color and configured thickness ([b9103e0](https://github.com/noir-desktop/noir-shell/commit/b9103e065abc7f8d621a7a10cefa97c75c85b2e9))
* **settings:** spring the navigation open and closed, use the noir-ui Tooltip on icon-only controls ([1d8238e](https://github.com/noir-desktop/noir-shell/commit/1d8238e4e3dfb307921aa98258062e6f76d7f2d7))
* **shell:** drive keybinds through the compat daemon ([8bbe0c7](https://github.com/noir-desktop/noir-shell/commit/8bbe0c7727bacb09a942a26ab26363f9020b16cc))
* **shell:** migrate remaining commands to the compat daemon ([1b634dc](https://github.com/noir-desktop/noir-shell/commit/1b634dcd89e38a8909b34f8906dd8f598864bade))


### Bug Fixes

* **bar:** expose maskItem for the surface input mask ([654ccc6](https://github.com/noir-desktop/noir-shell/commit/654ccc6dca62f78ad6c7970979df254500b2e47b))
* **bar:** merge duplicate onEffModeChanged handlers ([4615048](https://github.com/noir-desktop/noir-shell/commit/4615048dd17a4d99a5146d3d3acb59e2f1ee5a44))
* **bar:** spring the auto-hide slide like the settings sidebar, both ways ([b1a25a3](https://github.com/noir-desktop/noir-shell/commit/b1a25a3f3deed9a8176e60f25c2b1549a872fdc6))
* **compat:** gate radius, blur and display positions on daemon capabilities ([348deea](https://github.com/noir-desktop/noir-shell/commit/348deeaf301b6c9497ebceddeff18f4fb988d4ec))
* **compat:** redial the daemon until it greets the client ([8727ed7](https://github.com/noir-desktop/noir-shell/commit/8727ed78d267dc469668a5f7daaf28469c4035c8))
* **compat:** write to the client socket, which was never reached through root.socket ([f8a7ffd](https://github.com/noir-desktop/noir-shell/commit/f8a7ffd475ed73deb7fdae16eb5c3efa482658e0))
* **screenshot:** read the focused window and output through noir-compat ([ca15ce9](https://github.com/noir-desktop/noir-shell/commit/ca15ce9d5015422517cb471de961417857d12d8e))
* **settings:** describe each bar mode on the Bars card ([6fe6505](https://github.com/noir-desktop/noir-shell/commit/6fe65056425789cf184de2f8f9f4a01d1e2067ea))
* **settings:** keep the item board strips at width and wrap crowded zones ([5bd8d4f](https://github.com/noir-desktop/noir-shell/commit/5bd8d4f3dbb9f9c6c067b1db03842c0f50669f55))
* **settings:** list the connected monitors on the Bar page ([7f117b2](https://github.com/noir-desktop/noir-shell/commit/7f117b2225d10dbab803f49d043e84c006ab7faf))
* **settings:** resolve item board drops from the pointer and write each drop once ([9b82ee8](https://github.com/noir-desktop/noir-shell/commit/9b82ee8f59f6e8b7613782c409f917d7dc95cbf9))
* **settings:** show one launcher chip when the noir-launcher plugin replaces the built-in ([be1c8f2](https://github.com/noir-desktop/noir-shell/commit/be1c8f298557676ad38da6050f3d7fb2881c86d0))
* **settings:** show only the icon on item board chips, name on hover ([5dba484](https://github.com/noir-desktop/noir-shell/commit/5dba4848ca34bb099a13a2d449ca01d4111b6b0c))
* **settings:** snap dragged chips back and align zones to start, center and end ([ea5d7bd](https://github.com/noir-desktop/noir-shell/commit/ea5d7bdebeb6955da313e4c2fe9b6c57246ba843))
* **settings:** use the bar's sidebar icon on the item board ([6ffeaeb](https://github.com/noir-desktop/noir-shell/commit/6ffeaeb9652d555305eaa79dff99811a425c192c))
* **shell:** drop the outputs retry timer left from the daemon migration ([137ae5e](https://github.com/noir-desktop/noir-shell/commit/137ae5e6abf823e14a1fa36d54b93f5e2ef6c089))

## [0.29.0](https://github.com/noir-desktop/noir-shell/compare/v0.28.0...v0.29.0) (2026-12-24)


### Features

* **menus:** translucent desktop and tray menus with compositor blur ([b173194](https://github.com/noir-desktop/noir-shell/commit/b17319495b414270b842393156bdb56a791ac311))
* **widgets:** blur translucent widget cards through compositor regions ([e961687](https://github.com/noir-desktop/noir-shell/commit/e961687efe20b09c4763d08aee7aaa05c9cc07f7))


### Bug Fixes

* **bar:** match clock item spacing to icon items ([aeb95d7](https://github.com/noir-desktop/noir-shell/commit/aeb95d761d116c3b592856fbbd1b5862c7571d46))
* **blur:** compute blur regions in window coordinates and follow scale ([00de2f3](https://github.com/noir-desktop/noir-shell/commit/00de2f3a7ad2ef955bb71a64671ac0e1fe0649ea))
* **settings:** drop the card shadow under translucent windows ([2c14c30](https://github.com/noir-desktop/noir-shell/commit/2c14c30b49a2ed486cbbe9729bf067bbc2c7f0fb))
* **tray:** point hidden-icons chevron outward from bar edge ([c8edadf](https://github.com/noir-desktop/noir-shell/commit/c8edadfeb7a08b3871afb0581b71d18d556c43b5))

## [0.28.0](https://github.com/noir-desktop/noir-shell/compare/v0.27.0...v0.28.0) (2026-12-24)


### Features

* **bar:** switch workspaces on mouse wheel scroll ([6342da0](https://github.com/noir-desktop/noir-shell/commit/6342da0cd08d45c2b5712409c7e2175e4d3bb2b1))
* **blur:** add blur backend selector in BarPage and document in README ([96288e5](https://github.com/noir-desktop/noir-shell/commit/96288e5added89ae9f574cf4c29f7c237ccda424))
* **blur:** add blur_backend config and SettingsWindow blur region ([16817ed](https://github.com/noir-desktop/noir-shell/commit/16817ed1c7f8f8828dfbe50ae0dd1ac170122d24))
* **blur:** attach compositor blur regions to bar surface and panels ([f7448fc](https://github.com/noir-desktop/noir-shell/commit/f7448fc78a52fd72f9493c98f9e78fcfb6797683))
* **blur:** attach compositor blur regions to overlays ([2f53966](https://github.com/noir-desktop/noir-shell/commit/2f5396655d773a4a9c8cdb7a6a65bf6f93b188f9))


### Bug Fixes

* **blur:** remap bar and toast windows on blur backend switch ([12934cd](https://github.com/noir-desktop/noir-shell/commit/12934cd9a5eb32d052d8c95e29cc29f73028b601))

## [0.27.0](https://github.com/noir-desktop/noir-shell/compare/v0.26.0...v0.27.0) (2026-12-24)


### Features

* **shell:** render a plugin barComponent with per-icon tooltips ([218cd57](https://github.com/noir-desktop/noir-shell/commit/218cd57aff3ae4da9913edd1ba2b9e758f88dd90))

## [0.26.0](https://github.com/noir-desktop/noir-shell/compare/v0.25.0...v0.26.0) (2026-12-24)


### Features

* **shell:** add a picker shortcut to Settings, Wallpaper ([23c40db](https://github.com/noir-desktop/noir-shell/commit/23c40db8a39ab5fe8f1579666975917d047bdfc3))
* **shell:** add carousel control bar with filter, details and fit mode ([c9609fa](https://github.com/noir-desktop/noir-shell/commit/c9609fae22b5990006dfefd76ee13941f594a7ef))
* **shell:** add carousel helper with tested index logic ([07e5933](https://github.com/noir-desktop/noir-shell/commit/07e59331530b324f86ee4671d497f2e7163243ff))
* **shell:** gate SVG on daemon, empty folder and error states in carousel ([f21ad55](https://github.com/noir-desktop/noir-shell/commit/f21ad55286b6747bdba32132d9ec499b3993dcb8))
* **shell:** open full-screen wallpaper carousel with arrow browsing ([d237e6e](https://github.com/noir-desktop/noir-shell/commit/d237e6e043481411c3abfe0b69399a2a298a19f7))
* **shell:** retire grid picker, document wallpaper carousel ([ec7dadd](https://github.com/noir-desktop/noir-shell/commit/ec7dadd1b75b7d339998b2de90b15b491beaeb12))


### Bug Fixes

* **shell:** carousel follows the focused output, covers fullscreen windows and matches the design ([5f982d0](https://github.com/noir-desktop/noir-shell/commit/5f982d064290ecc4e572803bf0fd33092590b826))

## [0.25.0](https://github.com/noir-desktop/noir-shell/compare/v0.24.2...v0.25.0) (2026-12-23)


### Features

* **scripts:** add mem-compare.sh backend A/B harness ([97d7387](https://github.com/noir-desktop/noir-shell/commit/97d73875655f4f860581d264727ed25565878c4a))
* **scripts:** add mem-profile.sh memory harness ([221f652](https://github.com/noir-desktop/noir-shell/commit/221f65260d33a394117ea025138ea97661b75008))
* **shell:** add merged widget window placement helpers ([329e789](https://github.com/noir-desktop/noir-shell/commit/329e789180015337ed9556d88a4897aa72ef72f3))
* **shell:** add ownedPluginIds helper for bar plugin panels ([277822b](https://github.com/noir-desktop/noir-shell/commit/277822bb8ddfe9850b68345f3b09ce519c3dcb2e))
* **shell:** host plugin widget cards in the per-output window ([60320cb](https://github.com/noir-desktop/noir-shell/commit/60320cb858f4c320630e06c8c1f464c972527790))
* **shell:** load desktop menu and bar drag overlay on use ([22029c4](https://github.com/noir-desktop/noir-shell/commit/22029c4ce632eb0e1a37e16f0addefa7425764cf))
* **shell:** load notifications, OSD and sidebar windows on demand ([9adfe9e](https://github.com/noir-desktop/noir-shell/commit/9adfe9e9cd676832622a84df6b667f6bdc156d6b))
* **shell:** load owner-bound bar panels only in the owning bar ([f0fd194](https://github.com/noir-desktop/noir-shell/commit/f0fd194ad0d220c663aa8c460d10e5432a022318))
* **shell:** load picker, displays editor and screenshot windows on demand ([423efa1](https://github.com/noir-desktop/noir-shell/commit/423efa122931df2ecfc99a7c40f893d22a75852e))
* **shell:** run the wallpaper in the noir-wallpaper daemon with a Qt fallback ([acdef27](https://github.com/noir-desktop/noir-shell/commit/acdef278518886b0ca4701212c4ee2bab72a1048))


### Bug Fixes

* **scripts:** default mem-compare minimum wait to 240 seconds ([dfe64f7](https://github.com/noir-desktop/noir-shell/commit/dfe64f740fd10e4011c23c3680b920dfb5dbf716))
* **scripts:** wait for RSS to settle before mem-compare measures ([3c1f174](https://github.com/noir-desktop/noir-shell/commit/3c1f174ab35a120b93f057e349d0b0dffa805b4a))
* **shell:** merge bar onCompleted handlers ([50e66a9](https://github.com/noir-desktop/noir-shell/commit/50e66a909b93eeb6a70b99fc8267a39634e8fdba))
* **shell:** merge sidebar onCompleted handlers ([a9cec87](https://github.com/noir-desktop/noir-shell/commit/a9cec879500cc3e660533c8a7593baf36928ace7))
* **shell:** use fixed mask slots, repeater rejected in Region ([8cef31a](https://github.com/noir-desktop/noir-shell/commit/8cef31a145cf9a4adb9b93f90e53da86c35851ee))

## [0.24.2](https://github.com/noir-desktop/noir-shell/compare/v0.24.1...v0.24.2) (2026-12-23)


### Bug Fixes

* **settings:** bump noir-ui so Card and Row fill the settings pages ([abd710f](https://github.com/noir-desktop/noir-shell/commit/abd710fcfcf7bbba147753875fe262f5ba8495cf))

## [0.24.1](https://github.com/noir-desktop/noir-shell/compare/v0.24.0...v0.24.1) (2026-12-23)


### Bug Fixes

* **settings:** open ConfigWindow from bar/widgets and hide unconfigurable ([d355e25](https://github.com/noir-desktop/noir-shell/commit/d355e2550034ab169c6b847c87b83ba8b93159ff))
* **settings:** open SettingsWindow on the clicked bar's monitor ([75c062a](https://github.com/noir-desktop/noir-shell/commit/75c062a418b9cf151ba81667ca90be3fa9d74231))
* **ui:** clear real qmllint warnings in config window and wallpaper picker ([4dd67fd](https://github.com/noir-desktop/noir-shell/commit/4dd67fd300bfff8e111a6f7cc0aae236c1e561ca))
* **ui:** skip overlay window shadow when blur is on ([319a245](https://github.com/noir-desktop/noir-shell/commit/319a245ed56e0217a8f83ab2db79bcf16636b9cc))
* **ui:** take pencil, panel and rotate icons from noir-ui and drop ShellIcon ([4d98100](https://github.com/noir-desktop/noir-shell/commit/4d98100dea8d5d8b9c48507da279120481d2f3f1))
* **ui:** use noir-ui PanelPill for Edit widgets and drop accent border on Done ([d020aa2](https://github.com/noir-desktop/noir-shell/commit/d020aa2dbc268eb37295e9ccb9b1e6cd8783d892))
* **widgets:** hide plugin cards, sidebar icon and edit menu when disabled ([69a8def](https://github.com/noir-desktop/noir-shell/commit/69a8def27bcc9e27af77c3b9836b4dd0e05f0eed))

## [0.24.0](https://github.com/noir-desktop/noir-shell/compare/v0.23.1...v0.24.0) (2026-12-23)


### Features

* **ui:** use noir-ui v0.9.0 Avatar component ([76e9ca9](https://github.com/noir-desktop/noir-shell/commit/76e9ca9fbb2d4ac9c0114e79d3eb676947dfba59))


### Bug Fixes

* **ui:** sync overlay blur and opacity with bar settings ([81b203a](https://github.com/noir-desktop/noir-shell/commit/81b203a271e70ee2a6c3b11277929b44067ab03f))

## [0.23.1](https://github.com/noir-desktop/noir-shell/compare/v0.23.0...v0.23.1) (2026-12-23)


### Bug Fixes

* **ui:** follow Config.frameRadius on overlay windows ([f01e294](https://github.com/noir-desktop/noir-shell/commit/f01e29411c44da6432f83cb46c1ab749023978f6))

## [0.23.0](https://github.com/noir-desktop/noir-shell/compare/v0.22.0...v0.23.0) (2026-12-23)


### Features

* **config:** add sidebar and launcher keybinds with Umbriel sync ([a4f61b1](https://github.com/noir-desktop/noir-shell/commit/a4f61b1c7e2b3b64f8df514c7b71cb54d157248f))
* **settings:** add keybind capture control and Launcher page ([117d38b](https://github.com/noir-desktop/noir-shell/commit/117d38b3bfc94da596102e457b97a48a6c5c83a9))
* **settings:** add page groups, nav model, search and config target ([6b625f5](https://github.com/noir-desktop/noir-shell/commit/6b625f5eec317dc11727add7b3441d829314d1bd))
* **settings:** config window for widget and plugin ([3ab6c5d](https://github.com/noir-desktop/noir-shell/commit/3ab6c5d2c3db3224ca610a3bfb4a9d92079c888a))
* **settings:** home page and grouped registration ([1c0a500](https://github.com/noir-desktop/noir-shell/commit/1c0a500e7ca5d5558823449c6d0e68a1040c97d5))
* **settings:** plugins page and widget sidebar page ([3dcfd12](https://github.com/noir-desktop/noir-shell/commit/3dcfd1211679ea339cde00a1b69f03f55575c53b))
* **settings:** shared content with panel and window presentations ([f143dba](https://github.com/noir-desktop/noir-shell/commit/f143dbaabf69c54c91acdcd81f6f582b9635936d))
* **settings:** widgets page with configure buttons ([19e7d29](https://github.com/noir-desktop/noir-shell/commit/19e7d2920114af5e2a584cb2487b48482795e8b6))


### Bug Fixes

* **settings:** align Settings and Config windows with Paper design ([17c2229](https://github.com/noir-desktop/noir-shell/commit/17c2229ce8bf0c1419e62254aa833328af876370))
* **settings:** fix row spacing, icon scale and nav scroll ([8be1dd8](https://github.com/noir-desktop/noir-shell/commit/8be1dd869a09decc28beee52570c43b2ba1368de))
* **settings:** freeze presentation at open time ([3576db6](https://github.com/noir-desktop/noir-shell/commit/3576db621c2db6da1dd824c48ebcc962fa354921))
* **settings:** import Quickshell.Io for IpcHandler in SettingsPages ([3e1786f](https://github.com/noir-desktop/noir-shell/commit/3e1786f225f4fe4e10da203cc289e5c1ab1dd64f))
* **settings:** size panel to nav and page content ([b82c1a7](https://github.com/noir-desktop/noir-shell/commit/b82c1a7060e3e7fdffdcfce0e663ccc0a39e41e6))
* **settings:** switch presentation live and align home icons ([7f1f0bd](https://github.com/noir-desktop/noir-shell/commit/7f1f0bdd582716155a067fb5d36f9226717294bf))

## [0.22.0](https://github.com/noir-desktop/noir-shell/compare/v0.21.0...v0.22.0) (2026-12-23)


### Features

* **personalization:** add Personalization settings page ([5993c13](https://github.com/noir-desktop/noir-shell/commit/5993c138bdcda631bcf178a15f06b01c28284b5b))
* **personalization:** add wallpaper fit and profile config keys ([a60b7cb](https://github.com/noir-desktop/noir-shell/commit/a60b7cb55eaa710baae1c1d57d7ef6bf176b324d))
* **personalization:** apply wallpaper fit on the desktop ([fa19652](https://github.com/noir-desktop/noir-shell/commit/fa19652257429d173c4328d045b71b24bf2ca465))
* **personalization:** default display name to the system account name ([d9ae6db](https://github.com/noir-desktop/noir-shell/commit/d9ae6dba95ea61639c87305a74fc15cc87e1bf7b))
* **personalization:** default to linux login and sync profile to AccountsService ([8089b4e](https://github.com/noir-desktop/noir-shell/commit/8089b4e6f943231ebd69a7184ebf1fb5f0969b82))
* **personalization:** open Personalization from the profile card ([8a36183](https://github.com/noir-desktop/noir-shell/commit/8a361833ee69ab15187d4457c3d6b206fbc3cc0d))
* **personalization:** show configured name and avatar on profile card ([1171dbf](https://github.com/noir-desktop/noir-shell/commit/1171dbf6ba43f3cfad04aa7841e3193a9832bedf))


### Bug Fixes

* **personalization:** keep avatar picking alive when Settings closes ([d19941f](https://github.com/noir-desktop/noir-shell/commit/d19941f554fa6bdcec34db662a1570d979c1899e))
* **personalization:** load avatar with Image and OpacityMask ([ae72f36](https://github.com/noir-desktop/noir-shell/commit/ae72f369bda54747c10f06bd879976025a9abb3c))

## [0.21.0](https://github.com/noir-desktop/noir-shell/compare/v0.20.2...v0.21.0) (2026-12-23)


### Features

* **vpn:** list Tailscale and surface settings failures ([e396ec0](https://github.com/noir-desktop/noir-shell/commit/e396ec078cfd89a9a34dde347a1aed8015e4726b))
* **vpn:** open VPN panel from Wi-Fi panel footer ([c0dd1d1](https://github.com/noir-desktop/noir-shell/commit/c0dd1d172c16a4048ce4000415d4260384bea46f))


### Bug Fixes

* **vpn:** declare settingsSucceeded and settingsFailed signals ([2277d9a](https://github.com/noir-desktop/noir-shell/commit/2277d9a80806c935e25abe9d0c8e7d023ae1aa0b))

## [0.20.2](https://github.com/noir-desktop/noir-shell/compare/v0.20.1...v0.20.2) (2026-12-22)


### Bug Fixes

* **about:** sync shell version with release-please ([1c1a632](https://github.com/noir-desktop/noir-shell/commit/1c1a63284c9ea93d1ed68face7e5ac433da704bd))

## [0.20.1](https://github.com/noir-desktop/noir-shell/compare/v0.20.0...v0.20.1) (2026-12-22)


### Bug Fixes

* **launcher:** isolate launched apps in systemd user scope ([417a13f](https://github.com/noir-desktop/noir-shell/commit/417a13fbce18fddbf2d101426216923389301752))
* **plugins:** refresh native service after launcher activation ([25c3244](https://github.com/noir-desktop/noir-shell/commit/25c3244b5e74420c01179b30d8230ddf25f1ac4c))

## [0.20.0](https://github.com/noir-desktop/noir-shell/compare/v0.19.0...v0.20.0) (2026-12-22)


### Features

* **bar:** add bar clock/weather settings and custom clock format ([8671440](https://github.com/noir-desktop/noir-shell/commit/8671440936d0ed004adb61427ff6618978e80d5c))
* **bar:** add right-click context menu with Hide and Settings ([dc70cfb](https://github.com/noir-desktop/noir-shell/commit/dc70cfbaea1e6aa5edc06aa2f3a5c66e0593061b))
* **widgets:** add weather hourly card, responsive calendar and sidebar polish ([056e7c2](https://github.com/noir-desktop/noir-shell/commit/056e7c2db5b68e05021c287905b59e38f93ae8db))


### Bug Fixes

* **plugins:** hide disabled plugins from bar, widgets and configure ([cd5b683](https://github.com/noir-desktop/noir-shell/commit/cd5b683ac372a3c2693ef3c9ccb8a5d3b72620b2))

## [0.19.0](https://github.com/noir-desktop/noir-shell/compare/v0.18.0...v0.19.0) (2026-12-22)


### Features

* **plugins:** allow native plugins on three surfaces with launcher ([1e015c3](https://github.com/noir-desktop/noir-shell/commit/1e015c3bb226aecf266fe2099c00e554a260b603))
* **widgets:** add sidebar dock config and pure sidebar helpers ([f733637](https://github.com/noir-desktop/noir-shell/commit/f73363709e3ab9a249ddaffb2155f1e2277c112f)), closes [#89](https://github.com/noir-desktop/noir-shell/issues/89)
* **widgets:** add sidebar window, IPC target and bar item ([671de01](https://github.com/noir-desktop/noir-shell/commit/671de014b5dcc13379c6f08fd0e54c18b3a77ed8)), closes [#89](https://github.com/noir-desktop/noir-shell/issues/89)
* **widgets:** dock cards into the sidebar by drag, key and settings ([09751d4](https://github.com/noir-desktop/noir-shell/commit/09751d40edbb157b6ec998c67d0e0fd82001fde4)), closes [#89](https://github.com/noir-desktop/noir-shell/issues/89)
* **widgets:** show pencil icon and reset/done pills in sidebar header ([253fdf4](https://github.com/noir-desktop/noir-shell/commit/253fdf4b639fdd5b8d3fa6b6e56f4abdfabc7e7c))


### Bug Fixes

* **plugins:** hide panel header when native plugin draws its own ([edc68d3](https://github.com/noir-desktop/noir-shell/commit/edc68d3a872c19cf992adb1e943b7a817c93f626))
* **widgets:** animate all cards directly and match shell blur, opacity and radius ([5a87ef4](https://github.com/noir-desktop/noir-shell/commit/5a87ef490af59442ea89ca9cd391fe4b44c70912))
* **widgets:** animate sidebar reorder, show drop slot and unclip edit chrome ([eac69af](https://github.com/noir-desktop/noir-shell/commit/eac69af5d1ec1f4f31754c4a4775944735792a5a))
* **widgets:** declare required index on sidebar card delegate ([f3dff1f](https://github.com/noir-desktop/noir-shell/commit/f3dff1f800727cefd76190b49356bc9b637a280a))
* **widgets:** do not dock cards when sidebar is closed ([d1379df](https://github.com/noir-desktop/noir-shell/commit/d1379df7ac1ae2e534c361eb8b093a4138cc5ae6))
* **widgets:** dock desktop cards into open sidebar panel ([42493c9](https://github.com/noir-desktop/noir-shell/commit/42493c9b59a32fef70caf5871b30a2752dff3a88))
* **widgets:** keep open sidebar fixed on opened output ([8134c31](https://github.com/noir-desktop/noir-shell/commit/8134c31b91842475dcd0b2b013c3e6e19b36ada8))
* **widgets:** open sidebar on focused output ([66d3aee](https://github.com/noir-desktop/noir-shell/commit/66d3aee2d1b0fff86b1efc6bfefde2487e58c6ca))
* **widgets:** pass clicks through empty sidebar space in edit mode ([b38d63e](https://github.com/noir-desktop/noir-shell/commit/b38d63e828ad0bc57252cd2f1b09ef3eb9478f4b))
* **widgets:** persist card opacity and scale without reverting on blur ([f291a51](https://github.com/noir-desktop/noir-shell/commit/f291a5107322d107bb3fcacb30098c64019a55fb))
* **widgets:** preserve exact drop position on dock and undock ([779c531](https://github.com/noir-desktop/noir-shell/commit/779c531225418e672bfeb5d865dab8c5a17e31e5))
* **widgets:** put newly added cards in the first free grid cell ([e847d6b](https://github.com/noir-desktop/noir-shell/commit/e847d6bcf80d89efc9ee0a249c91d6a3730c6491))
* **widgets:** remove floating edit toolbar from desktop ([cd11377](https://github.com/noir-desktop/noir-shell/commit/cd11377fa8c3bd2c4a82e3b8e3f06ca50ba9c038))
* **widgets:** remove pin button from sidebar cards outside edit mode ([b5dcab4](https://github.com/noir-desktop/noir-shell/commit/b5dcab42530205bcf8f6bcd443537832b886717e))
* **widgets:** remove six-dot grip tab from edit mode cards ([e384f88](https://github.com/noir-desktop/noir-shell/commit/e384f88762ba9fce99da3a7b5710874abe165be8))
* **widgets:** render pencil.svg in sidebar edit button ([a0f9aa9](https://github.com/noir-desktop/noir-shell/commit/a0f9aa99221e0a76134d6fd5b80404cfb6451f0e))
* **widgets:** sync popover sliders when liveOpacity or liveScale changes ([ea16d01](https://github.com/noir-desktop/noir-shell/commit/ea16d0138b70007e1067275359d38305d7bd5510))
* **widgets:** unify sidebar edit mode with desktop card controls ([658bc0b](https://github.com/noir-desktop/noir-shell/commit/658bc0bd063c11675c6884bbbcb344ecccb1a171))
* **widgets:** unify widgets settings page and update docs ([9c4c02b](https://github.com/noir-desktop/noir-shell/commit/9c4c02b1d40786ace8f96597d18ac4f258b105af))
* **widgets:** use panel-top icon for sidebar bar item ([e3e2770](https://github.com/noir-desktop/noir-shell/commit/e3e2770b94d16414a3aaa977c81bace6b0412aff))
* **widgets:** use vertical panel-right/panel-left icons for sidebar bar item ([0fd4833](https://github.com/noir-desktop/noir-shell/commit/0fd48331bc52ea9b172183affb18994a16da192b))

## [0.18.0](https://github.com/noir-desktop/noir-shell/compare/v0.17.0...v0.18.0) (2026-12-22)


### Features

* **plugins:** omit widget plugins from settings sidebar ([80d1b09](https://github.com/noir-desktop/noir-shell/commit/80d1b099c7c98ce6db219cd5b6250921f2c8f6d0))
* **widgets:** apply background, opacity and scale on cards ([845ba9a](https://github.com/noir-desktop/noir-shell/commit/845ba9a0ffad178f743af5354c8ff4b6f3589532))
* **widgets:** customize clock and weather display ([828ae72](https://github.com/noir-desktop/noir-shell/commit/828ae72111f7ad9175cd7ae5a8285164286c9e0e))
* **widgets:** parse card size and style in the config ([de03247](https://github.com/noir-desktop/noir-shell/commit/de03247630ea9abdf6d814c2829ca1f6dc1e06e5))
* **widgets:** per-card settings popover with gear button ([8a143f9](https://github.com/noir-desktop/noir-shell/commit/8a143f9e1830b15d6af424d61fd867e9e0dc5639))
* **widgets:** remove fixed width and height ceilings ([f6e2ac5](https://github.com/noir-desktop/noir-shell/commit/f6e2ac55c121d1a2c0f973d879dba5bd0425fb39))
* **widgets:** render cards at the saved size ([a12f873](https://github.com/noir-desktop/noir-shell/commit/a12f8732d6e0ba3900650ffc7d316e3002d3f5f2))
* **widgets:** render plugin settings inside widget popover ([fc1691a](https://github.com/noir-desktop/noir-shell/commit/fc1691a4838974125b1306ee0d01ecd424121566))
* **widgets:** resize cards in edit mode ([8d922b7](https://github.com/noir-desktop/noir-shell/commit/8d922b7741a8bed048469e83d2b91463220d8447))
* **widgets:** share system display settings with panel ([78f5745](https://github.com/noir-desktop/noir-shell/commit/78f57450cc9ef9bb71eb55eff8c1bdb813886d62))
* **widgets:** snap to alignment guides while dragging and resizing ([444566e](https://github.com/noir-desktop/noir-shell/commit/444566eb93557cb0abeb5c5ec900e4512cf32201))


### Bug Fixes

* **widgets:** arrange every widget on reset ([384974b](https://github.com/noir-desktop/noir-shell/commit/384974b0ef711b1090b1f4e38abe80ae58cdf562))
* **widgets:** dismiss settings popover on outside click ([a37e8a1](https://github.com/noir-desktop/noir-shell/commit/a37e8a161585eaa59cd7a853e12b5bd82cd5309f))
* **widgets:** fill plugin card content area ([9680a4b](https://github.com/noir-desktop/noir-shell/commit/9680a4b6852b705fea6a570961751c672104bef3))
* **widgets:** fit clock font to actual time text ([d2e312d](https://github.com/noir-desktop/noir-shell/commit/d2e312d5068e74ad0317da4a3c0aca182d0523db))
* **widgets:** fit system and weather default content ([2bb1dfb](https://github.com/noir-desktop/noir-shell/commit/2bb1dfb379fad3df73145ade2d3e6f3cba91f874))
* **widgets:** keep content visible when background is none ([947752d](https://github.com/noir-desktop/noir-shell/commit/947752df242f85d33330a2a2c2367762f17a9c95))
* **widgets:** render transparent card shadow on viewport ([79beaca](https://github.com/noir-desktop/noir-shell/commit/79beacaa2689616585e20222032658e9dc564abf))
* **widgets:** scale clock and weather fonts with card size ([8651e51](https://github.com/noir-desktop/noir-shell/commit/8651e51e1281cfd4eb49788caf55ec68b915df29))

## [0.17.0](https://github.com/noir-desktop/noir-shell/compare/v0.16.0...v0.17.0) (2026-12-21)


### Features

* **calendar:** add Today button off the current month ([fd4bf92](https://github.com/noir-desktop/noir-shell/commit/fd4bf92ff8f375511747e864737eaee7aa21f95d))
* **widgets:** calendar and music cards plus widget spectrum demand ([17d59cd](https://github.com/noir-desktop/noir-shell/commit/17d59cdb331960fcc1e43d661cceffaad325ac7b))
* **widgets:** click-through plugin cards unless interactive ([fc60d09](https://github.com/noir-desktop/noir-shell/commit/fc60d094518c4b30a000d30bf1b9abd8e3147b8e))
* **widgets:** use toggle instead of add/remove buttons for plugin widgets ([d978741](https://github.com/noir-desktop/noir-shell/commit/d978741db80f65800e63a4d43dcb40e7829a5c16))


### Bug Fixes

* **plugins:** support QVariantList options in PluginSettingsPage ([0289524](https://github.com/noir-desktop/noir-shell/commit/028952417bec117db5169f3a336a9d0f03fe6fc6))
* **widgets:** activate and clamp plugin cards on desktop ([d5f2a7a](https://github.com/noir-desktop/noir-shell/commit/d5f2a7a7d4be5f497ca2f123b5862343b8d635c5))
* **widgets:** add prev/next month navigation and mask to CalendarWidget ([65698de](https://github.com/noir-desktop/noir-shell/commit/65698ded2666a5eb155625bad82de177bb7a8b40))
* **widgets:** align MusicWidget buttons, placeholder and empty subtitle with Paper ([2212644](https://github.com/noir-desktop/noir-shell/commit/2212644d1e6f89e01022c4da5b6bca3b78bfc65d))
* **widgets:** allow adding disabled widget plugins from WidgetsPage ([d342199](https://github.com/noir-desktop/noir-shell/commit/d342199c74b8d551f8b7439c496f7b5b7f1248aa))
* **widgets:** hide drag cursor outside edit mode in WidgetFrame ([f3af2c5](https://github.com/noir-desktop/noir-shell/commit/f3af2c585b271cb246d28b7de33b476ba3d9a34f))
* **widgets:** import Quickshell for SystemClock in CalendarWidget ([6c9f991](https://github.com/noir-desktop/noir-shell/commit/6c9f991fe0660ce18a051b1d9267d594aa8de241))
* **widgets:** use per-window token for plugin spectrum demand ([13d2a6f](https://github.com/noir-desktop/noir-shell/commit/13d2a6f563ee392775f9bd2988ac1540bd1e2eca))
* **widgets:** wrap plugin widgetComponent in WidgetCard and generalize interactive mask ([b274392](https://github.com/noir-desktop/noir-shell/commit/b274392a14cb691e36a81061a76dff66ec5b308c))

## [0.16.0](https://github.com/noir-desktop/noir-shell/compare/v0.15.0...v0.16.0) (2026-12-21)


### Features

* **widgets:** add cross-monitor drag ghost and visibility IPC ([1b22731](https://github.com/noir-desktop/noir-shell/commit/1b22731ee3aa24414aae61d61139a135a42e607f))


### Bug Fixes

* **widgets:** sync margins and card offsets with Wayland surface configure ([1f47679](https://github.com/noir-desktop/noir-shell/commit/1f4767908dad750b94004cd8c724234f63b2c46e))

## [0.15.0](https://github.com/noir-desktop/noir-shell/compare/v0.14.2...v0.15.0) (2026-12-21)


### Features

* **plugins:** widgets surface in manifests and host ([01c94c6](https://github.com/noir-desktop/noir-shell/commit/01c94c6288963c283bf2af2890dde9090a3fac34))
* **shell:** edit widgets on the desktop with drag ([6cd1e09](https://github.com/noir-desktop/noir-shell/commit/6cd1e092c70458495cdadfcfadf8c83f759848f6))
* **shell:** parse widget layout and add placement helpers ([78a9734](https://github.com/noir-desktop/noir-shell/commit/78a9734e71a2e286e81f13eaa3fef8cdf286b06c))
* **shell:** place one widget surface per output from config ([19a314f](https://github.com/noir-desktop/noir-shell/commit/19a314fc96ccb3abc8cce498c9c6242346f3143d))
* **widgets:** cross-monitor drop, output chips and keyboard path ([48a34f6](https://github.com/noir-desktop/noir-shell/commit/48a34f60870d9051ae90dcb42c5a160f89ed9115))
* **widgets:** membership list, plugin layout entries and reset fix ([df2c0c5](https://github.com/noir-desktop/noir-shell/commit/df2c0c5f43e0476723cb4235944e8bf555900224))
* **widgets:** move edit layout toggle to settings card header ([462ec02](https://github.com/noir-desktop/noir-shell/commit/462ec0234b25fc30a7edbc20615b494490e54dd3))
* **widgets:** plugin widget cards on the desktop ([dec21cd](https://github.com/noir-desktop/noir-shell/commit/dec21cdb7fcdafaf74a35f532beac38bcb9f29e5))
* **widgets:** plugin widgets gallery with add, remove and configure ([0cb937a](https://github.com/noir-desktop/noir-shell/commit/0cb937a41f703b55b07a12a5d60a83c7c8a938cb))


### Bug Fixes

* **widgets:** accept Quickshell screen sequences, not just JS Arrays ([edf53dd](https://github.com/noir-desktop/noir-shell/commit/edf53dd1660c30e320e037d3bb35c88cd6713faf))
* **widgets:** array-model delegates use modelData, not model ([162e105](https://github.com/noir-desktop/noir-shell/commit/162e105bbf840556910d2ddccce1bdaa4190cfd9))
* **widgets:** focus ring without ShapePath.visible (not an Item property) ([177c11c](https://github.com/noir-desktop/noir-shell/commit/177c11c0108c97c7e222660a12628db3feca6c6d))
* **widgets:** missing Quickshell.Io import for IpcHandler ([e54c238](https://github.com/noir-desktop/noir-shell/commit/e54c2388700e0072f092bf9ddb915727024a734d))
* **widgets:** preserve grab offset on drop and match Paper edit visuals ([89f2d19](https://github.com/noir-desktop/noir-shell/commit/89f2d19a0771bf5512c2468a7a96213fdc818354))
* **widgets:** restore visual WidgetCard, interactive wrapper becomes WidgetFrame ([3a004de](https://github.com/noir-desktop/noir-shell/commit/3a004de6a8fd99ea8e1c254768c460ccf3c17f16))
* **widgets:** unified widget list and single debug cleanup ([57a0598](https://github.com/noir-desktop/noir-shell/commit/57a0598ff4ac771d76b7ec2df299dc08a433dbca))
* **widgets:** WidgetCard object literal syntax and Controls import alias ([0ef784b](https://github.com/noir-desktop/noir-shell/commit/0ef784bc6936bb94afc01fddd96a503b8af27df4))

## [0.14.2](https://github.com/noir-desktop/noir-shell/compare/v0.14.1...v0.14.2) (2026-12-21)


### Bug Fixes

* **shell:** paint notification cards with a solid background ([2f4a6ff](https://github.com/noir-desktop/noir-shell/commit/2f4a6ff7d9d463d96c5e841931b4877788dea69b))

## [0.14.1](https://github.com/noir-desktop/noir-shell/compare/v0.14.0...v0.14.1) (2026-12-21)


### Bug Fixes

* **shell:** hug plugin surface badge to the plugin name ([5c3f411](https://github.com/noir-desktop/noir-shell/commit/5c3f4118fda7c7629d845b9ec1968175518224c4))
* **shell:** show native launcher button only without the plugin ([e3c62e6](https://github.com/noir-desktop/noir-shell/commit/e3c62e6819baa2de2d6123616642ef6f96a1808e))

## [0.14.0](https://github.com/noir-desktop/noir-shell/compare/v0.13.0...v0.14.0) (2026-12-21)


### Features

* **shell:** link shell noir-ui into qml plugin folders on discovery ([83d148b](https://github.com/noir-desktop/noir-shell/commit/83d148b4ba9f3ecfab8c1b6397ef3bb917e1a844))

## [0.13.0](https://github.com/noir-desktop/noir-shell/compare/v0.12.0...v0.13.0) (2026-12-21)


### Features

* **plugins:** expose launcher provider operations ([b82f9c7](https://github.com/noir-desktop/noir-shell/commit/b82f9c7919f64007cd84d9344157ecf8e2c78d2b))
* **plugins:** respect plugin surfaces in the bar ([3d06790](https://github.com/noir-desktop/noir-shell/commit/3d06790eca4a35eb28900c650e956596d8aa94e8))
* **plugins:** support launcher adapter requests ([0a1a4eb](https://github.com/noir-desktop/noir-shell/commit/0a1a4eb3c8a6376fd11de7e062dc1719ac601c1d))
* **plugins:** validate manifest surfaces ([a794113](https://github.com/noir-desktop/noir-shell/commit/a79411307bf8c0c0fb48f48ffdf2e0f3d7b0f44b))


### Bug Fixes

* **plugins:** expose shell motion to native launcher ([853b5c7](https://github.com/noir-desktop/noir-shell/commit/853b5c7ca16acb3d4699390704057cf2193037e8))
* **plugins:** integrate launcher provider host safely ([0665b7d](https://github.com/noir-desktop/noir-shell/commit/0665b7d3f9b8f49409181fdfa6c67939be0fab46))
* **plugins:** match launcher contract limits and cancel queries ([9e15f27](https://github.com/noir-desktop/noir-shell/commit/9e15f27072a56720aade10c8935ffec8036ffa21))
* **shell:** hide launcher bar item when its plugin is off ([cfb48f4](https://github.com/noir-desktop/noir-shell/commit/cfb48f4c6ddc0e6f4e698d1f773983de562da26c))

## [0.12.0](https://github.com/noir-desktop/noir-shell/compare/v0.11.0...v0.12.0) (2026-12-21)


### Features

* **shell:** hide wallpaper and desktop widgets while game mode is on ([fca1d01](https://github.com/noir-desktop/noir-shell/commit/fca1d014f3d664672a2e849a06a5b93abbc96bae))


### Performance Improvements

* **metrics:** sample only while a bar item, card or panel reads the values ([337c9a0](https://github.com/noir-desktop/noir-shell/commit/337c9a09f1752aade731c1587178a19e97a666c6))
* **wallpaper:** decode at output size and release the hidden image ([494df67](https://github.com/noir-desktop/noir-shell/commit/494df676e48fdafd0a2b0f831ff464b21f6447fd))
* **widgets:** blur the card shadow from a content-free twin ([7a58a1a](https://github.com/noir-desktop/noir-shell/commit/7a58a1ae86e5c7070832a2c227e66368dbd6f6ea))
* **widgets:** stop the System card from requesting the process list ([0f045c7](https://github.com/noir-desktop/noir-shell/commit/0f045c7aec567c251a2dcace2d9d9f2830799350))

## [0.11.0](https://github.com/noir-desktop/noir-shell/compare/v0.10.1...v0.11.0) (2026-12-19)


### Features

* **settings:** add Widgets page and document desktop widgets ([6fff9bd](https://github.com/noir-desktop/noir-shell/commit/6fff9bd1a514187c4c2d17969cc2426d5a469c41))
* **widgets:** add desktop widget surface and cards ([2e89ddd](https://github.com/noir-desktop/noir-shell/commit/2e89dddb80473ff979d4cd5646da9893cddf8645))

## [0.10.1](https://github.com/noir-desktop/noir-shell/compare/v0.10.0...v0.10.1) (2026-12-19)


### Bug Fixes

* **notifications:** pin toasts to the top-right corner ([8d5abc5](https://github.com/noir-desktop/noir-shell/commit/8d5abc58a661f250a9d5c7da6b71912d31d38583))

## [0.10.0](https://github.com/noir-desktop/noir-shell/compare/v0.9.0...v0.10.0) (2026-12-19)


### Features

* **plugins:** support closeRequested signal on native plugin panels ([b7bc97b](https://github.com/noir-desktop/noir-shell/commit/b7bc97b0a9d1666e8cb5d0179dd83ba6c1381725))


### Bug Fixes

* **plugins:** style PluginSettingsPage with noir-ui and SettingsRow ([29ba663](https://github.com/noir-desktop/noir-shell/commit/29ba663f9ff3545a2dad0f41e0f10b66a8d99375))

## [0.9.0](https://github.com/noir-desktop/noir-shell/compare/v0.8.0...v0.9.0) (2026-12-19)


### Features

* **plugins:** add per-plugin settings pages ([7f127e6](https://github.com/noir-desktop/noir-shell/commit/7f127e6a679f2e53efeb7aefa8d6d40fbbc3e85b))
* **plugins:** add per-plugin settings schema logic ([1590865](https://github.com/noir-desktop/noir-shell/commit/159086509b69c35ae5b742464493c9825ae72ef5))
* **plugins:** add plugin settings entry points ([f0ca273](https://github.com/noir-desktop/noir-shell/commit/f0ca27331c94e7bb4d5aa48506ca5bf3bfe3053d))
* **plugins:** store and deliver plugin settings ([1f857f2](https://github.com/noir-desktop/noir-shell/commit/1f857f21f4d68a31124bd836409bfa1533079d10))


### Bug Fixes

* **plugins:** guard control bindings and scope save errors per row ([ab4fed0](https://github.com/noir-desktop/noir-shell/commit/ab4fed0c4c19987117c112679b83fcaf8b7506f6))
* **plugins:** read settings schema from normalized entry.settings ([dc79913](https://github.com/noir-desktop/noir-shell/commit/dc79913f70a95b35221055fb517427374537fad0))
* **plugins:** register local plugin settings pages ([cd3b880](https://github.com/noir-desktop/noir-shell/commit/cd3b880d7713ecf40142ef8cfad5c6c55cd0cb73))
* **plugins:** use plugin slug in settings file path ([b2be268](https://github.com/noir-desktop/noir-shell/commit/b2be26861f97979bea48287be4a4980ef9e08ea4))
* **settings:** expose unregister and accept max-length plugin page ids ([413bd6f](https://github.com/noir-desktop/noir-shell/commit/413bd6f32fbd913c88b125a9198ca7a98e975dcb))

## [0.8.0](https://github.com/noir-desktop/noir-shell/compare/v0.7.0...v0.8.0) (2026-12-19)


### Features

* **shell:** add pure output failure records ([bdbabc9](https://github.com/noir-desktop/noir-shell/commit/bdbabc9cce77561f18d8ecc122db4b3894715f38))
* **shell:** isolate failed output bars ([4ec2950](https://github.com/noir-desktop/noir-shell/commit/4ec295079f2b7ee5d564492d312f104e47cb40b5))
* **shell:** retry failed output bars ([6b45b62](https://github.com/noir-desktop/noir-shell/commit/6b45b62550a4f2e9ea69997f14dfd44d79c06ea6))

## [0.7.0](https://github.com/noir-desktop/noir-shell/compare/v0.6.2...v0.7.0) (2026-12-19)


### Features

* **power:** add idle screen lock before hibernation ([4187658](https://github.com/noir-desktop/noir-shell/commit/4187658aa94bde80258f0369608fed3c317cd9f2))

## [0.6.2](https://github.com/noir-desktop/noir-shell/compare/v0.6.1...v0.6.2) (2026-12-18)


### Bug Fixes

* **ui:** use Noir UI v0.8.2 icon rendering ([baa0746](https://github.com/noir-desktop/noir-shell/commit/baa07469133479f3e7738ee66f3e28a64bab9671))

## [0.6.1](https://github.com/noir-desktop/noir-shell/compare/v0.6.0...v0.6.1) (2026-12-18)


### Bug Fixes

* **plugins:** match bar hover and active states ([7e898e8](https://github.com/noir-desktop/noir-shell/commit/7e898e801a5da812b8bf96efa2ba385a22f1905e))

## [0.6.0](https://github.com/noir-desktop/noir-shell/compare/v0.5.1...v0.6.0) (2026-12-18)


### Features

* **plugins:** render circular countdown progress ([06c1e40](https://github.com/noir-desktop/noir-shell/commit/06c1e40c09c6257e449aa49dccb0861d0c62c7a6))
* **plugins:** support actions and live countdowns ([75efcab](https://github.com/noir-desktop/noir-shell/commit/75efcab57ffb1577efe890be8791bf65d5941542))
* **plugins:** support native QML and extract AI usage ([99780d9](https://github.com/noir-desktop/noir-shell/commit/99780d9928b126f559aab2f3c99d93f7adb98579))


### Bug Fixes

* **plugins:** isolate responses and bar item placement ([5ac9d83](https://github.com/noir-desktop/noir-shell/commit/5ac9d838f40f0e1a38b96b538cd667d5959c4799))

## [0.5.1](https://github.com/noir-desktop/noir-shell/compare/v0.5.0...v0.5.1) (2026-12-18)


### Bug Fixes

* **bar:** center icon-only content inside BarItem ([425410f](https://github.com/noir-desktop/noir-shell/commit/425410f7cc518887b03b8d26e3517834da34a947))
* **bar:** unify narrow icon-only cell width in BarGroupProxy ([2e22dd2](https://github.com/noir-desktop/noir-shell/commit/2e22dd2b0b4fd23c8611c7be8e6df55b674ffd40))

## [Unreleased]

## [0.5.0] - 2026-12-17

### Added

- Add `ShellSurface` fullscreen overlay host with SDF concave panel fillets and edge frames on bar-less outputs.
- Add Battery bar item, Battery panel, power profiles and opt-in idle hibernation settings.
- Add System activity monitor process ranking and sorting by CPU and memory (RSS).
- Add Cava audio spectrum visualizer in the Media bar item and panel with Settings controls.
- Add hardware media/brightness key IPC bindings, centered OSD indicators and volume chime.
- Add built-in and personal Plugin Host (`Weather`, `Updates` and local user plugins) and desktop right-click context menu.
- Add floating Display Arrangement editor (`wlr-randr`) with edge snapping and 15-second keep-or-revert confirmation.

### Changed

- Update `noir-ui` dependency to `v0.8.1` and include Flatpak in the default Updates command.

---

## [0.4.0] - 2026-12-16

### Added

- Split Clock, Media, Weather and Settings into dedicated anchored panels and add the Settings About page with diagnostics.
- Add notification toast chime with suppress-sound hint support.
- Add Paper frame ring, optional four-bar layout, `RectangularShadow` panels and `FrameProbe` motion tooling.
- Add `Super+Click` bar item drag-and-drop, per-bar monitor selection, opacity/blur toggles and hidden items editor.

---

## [0.3.0] - 2026-12-14

### Added

- Add Wallpaper manager with cross-fading background layer, floating `WallpaperPicker` and instant-apply Settings page.
- Add Umbriel workspace indicator and switcher dots in the bar, plus Umbriel startup integration.
- Add native screenshot capture overlay and annotation editor with export, format selection and Settings page.

### Fixed

- Polish bar tooltips, workspace dot animations and Updates dismiss/middle-click behavior.

---

## [0.2.0] - 2026-12-14

### Added

- Add Settings host with page registry, Theme selector page and Bar height settings page.
- Add System Tray bar row with pinned icons, hidden-icons popover and DBusMenu context menus with keyboard navigation.
- Add Arch Updates bar item and panel with grouped updates, history and cache.

---

## [0.1.0] - 2026-12-14

### Added

- Add the Quickshell/QML bottom bar with configurable `bar.height`, exclusive zone, glass backdrop and click-through input regions.
- Add localized clock and six-week monthly calendar popover with keyboard and pointer month navigation.
- Add Overview popover, Session menu, Launcher button, Audio (PipeWire) panel, Bluetooth panel, Wi-Fi/Network panel, Brightness & Night Light panel, Weather panel and MPRIS Media panel.
- Add AI Usage bar item and panel with Claude, Codex, Antigravity and Muse quota tracking.
- Add JSON theme loader with Noir dark and light palettes, and integrate shared tokens, icons and motion from the `noir-ui` submodule (`v0.4.0`).

---
