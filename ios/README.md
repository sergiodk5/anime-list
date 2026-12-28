# Anime Player (iPhone)

A small browser for anichi that blocks popups and adds the extension's tracking controls.

1. Run `npm run build:ios` from the repository root. Repeat it after changing anything in `src/`.
2. Create `ios/Config/Local.xcconfig` with `DEVELOPMENT_TEAM = <your team ID>`. Git ignores it. Don't pick a team in Xcode, because that writes the ID into the project file.
3. Open `ios/AnimePlayer.xcodeproj` in Xcode and run it on your iPhone.
