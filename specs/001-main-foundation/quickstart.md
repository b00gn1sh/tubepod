# Quickstart: TubePod

**Version**: 1.0 (MVP)
**Platform**: macOS 13.0+ (Ventura and later)

## Prerequisites

- macOS 13.0 or later
- Xcode 15.0+ (for building from source)
- Apple Developer account (for code signing)

## Building from Source

### 1. Clone the Repository

```bash
git clone https://github.com/yourusername/tubepod.git
cd tubepod
```

### 2. Open in Xcode

```bash
open TubePod.xcodeproj
```

### 3. Configure Signing

1. Select the TubePod target
2. Go to Signing & Capabilities
3. Select your development team
4. Update the bundle identifier if needed (e.g., `com.yourname.tubepod`)

### 4. Build and Run

```bash
# Via Xcode
Cmd+R

# Or via command line
xcodebuild -scheme TubePod -configuration Debug build
```

## First Launch

1. **Grant Network Access**: On first launch, macOS may prompt for network access. Allow it—TubePod needs to load youtube.com.

2. **Sign In (Optional)**: Click YouTube's sign-in button to access your subscriptions, history, and Premium benefits.

3. **Browse**: The home page displays videos as a text-only list. Hover over any item to preview its thumbnail.

4. **Watch**: Click a video title to open the watch page with a clean, distraction-free layout.

## Keyboard Shortcuts

### Playback

| Shortcut | Action |
|----------|--------|
| `Space` | Play / Pause |
| `←` | Seek back 10 seconds |
| `→` | Seek forward 10 seconds |
| `↑` | Volume up |
| `↓` | Volume down |

### Navigation

| Shortcut | Action |
|----------|--------|
| `⌘H` | Go to Home |
| `⌘S` | Go to Subscriptions |
| `⌘Y` | Go to History |
| `⌘[` | Back |
| `⌘]` | Forward |

### Windows

| Shortcut | Action |
|----------|--------|
| `⌘M` | Toggle Mini Player |
| `⌘⇧F` | Toggle Floating Mode |

## Mini Player

1. Start playing a video in the main window
2. Press `⌘M` to open the mini player
3. The mini player floats above other windows
4. Drag to reposition; resize by dragging edges
5. Minimum size: 200×150 pixels (YouTube requirement)

## Appearance

TubePod supports light and dark modes:

1. Open Preferences (`⌘,`)
2. Select "Light" or "Dark" appearance
3. The interface updates immediately

**Default**: Light mode (classic iPod aesthetic)

## Troubleshooting

### YouTube won't load

- Check your internet connection
- Verify TubePod has network access (System Settings → Privacy & Security → Firewall)
- Try quitting and relaunching

### Sign-in not working

- Ensure you're using Google's standard sign-in flow
- Clear website data: Preferences → Privacy → Clear Website Data
- Try signing in via Safari first, then TubePod

### CSS styling not applied

- The app may need a moment to inject CSS on first load
- Try pressing `⌘R` to reload the page
- If YouTube changed their DOM, check for app updates

### Mini player not floating

- Ensure "Floating Mode" is enabled (`⌘⇧F`)
- The mini player should stay visible across Spaces
- Some fullscreen apps may cover the mini player

## Development

### Running Tests

```bash
# Unit tests
xcodebuild test -scheme TubePod -destination 'platform=macOS'

# UI tests
xcodebuild test -scheme TubePodUITests -destination 'platform=macOS'
```

### Debug CSS

CSS files are in `TubePod/Resources/Styles/`:
- `light-mode.css` — Light appearance
- `dark-mode.css` — Dark appearance

Edit these files and rebuild to iterate on styling.

### Debug JavaScript Bridge

Enable Safari Web Inspector for debugging:
1. Safari → Settings → Advanced → Enable "Show Develop menu"
2. Run TubePod
3. Develop → TubePod → youtube.com
4. Use Console to test `window.TubePod` methods

## Verification Checklist

After building, verify these acceptance criteria:

- [ ] App launches within 3 seconds
- [ ] YouTube home page loads within 5 seconds
- [ ] Video list displays as text only (no thumbnails visible)
- [ ] Hovering reveals thumbnail in preview pane
- [ ] Clicking video opens clean watch page (no sidebar/comments)
- [ ] Space bar toggles play/pause
- [ ] Arrow keys seek 10 seconds
- [ ] `⌘H` navigates to home
- [ ] Mini player floats above other apps
- [ ] Window positions persist after restart
- [ ] YouTube Shorts are completely hidden

## Support

- **Issues**: [GitHub Issues](https://github.com/yourusername/tubepod/issues)
- **Documentation**: See `specs/001-main-foundation/` for detailed specifications
