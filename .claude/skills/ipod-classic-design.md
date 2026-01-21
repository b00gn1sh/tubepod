---
name: ipod-classic-design
description: Design expertise for recreating the classic iPod Video (5th generation) interface aesthetic. Use when designing interfaces inspired by classic Apple design language, implementing iPod-style navigation patterns, creating nostalgic Apple UI, or building apps with the iPod Video visual style. Covers typography, color palette, list-based navigation, and the specific visual elements of the 2005-era iPod experience.
---

# iPod Classic Design Expert

Design system and patterns for the iPod Video (5th generation, 2005) interface.

## Design Philosophy

The iPod Video interface embodies Apple's pre-iOS design language: **functional minimalism with high contrast legibility**. Every pixel serves a purpose. No gradients for decoration, no shadows for depth—just pure information hierarchy through type, spacing, and selective use of highlight color.

### Core Principles
1. **Text is the interface** - Lists of words, not icons or images
2. **One focal point** - Single thumbnail, selected item highlighted, nothing else competing
3. **Physical metaphor** - Interface responds like scrolling through a physical list
4. **High contrast** - White background, black text, blue highlight (always legible)
5. **No chrome** - Minimal window decoration, content fills the space

## Visual Specifications

### Color Palette

```
Background:        #FFFFFF (pure white)
Primary Text:      #000000 (pure black)
Secondary Text:    #666666 (gray, for subtitles/metadata)
Selection:         #3478F6 (iPod blue, inverted text to white)
Selection Text:    #FFFFFF
Divider Lines:     #CCCCCC (subtle gray hairlines)
Scrollbar Track:   #E5E5E5
Scrollbar Thumb:   #888888
```

The selection blue is the signature color. It spans the full width of the list, creating a horizontal bar that moves with navigation.

### Typography

**Original iPod used Chicago (bitmap) and later Myriad/Podium Sans.**

For modern recreation, use:
- **Primary Font**: SF Pro Display (macOS system) or Helvetica Neue
- **Weights**: Regular for list items, Medium for titles/headers
- **Sizes**:
  - List item title: 13pt
  - List item subtitle: 11pt
  - Header/Now Playing: 14pt Medium
  - Menu title: 12pt Medium

**Character rendering**: Crisp, no anti-aliasing blur. The iPod had sharp pixel-aligned text.

### Spacing System

```
List row height:     44pt (touch-friendly, matches original)
Horizontal padding:  16pt
Vertical padding:    8pt between text lines
Section header:      28pt height
Divider thickness:   0.5pt (hairline)
Thumbnail size:      80×80pt (or 60×60pt for smaller lists)
```

### Layout Anatomy

```
┌─────────────────────────────────────┐
│  ◀ Back        Music         ⏵ Now │  ← Header bar (gray bg optional)
├─────────────────────────────────────┤
│  Playlists                      >  │
│  Artists                        >  │
│ ████████████████████████████████  │  ← Selected (full blue bar)
│ █ Albums                      > █ │  ← White text when selected
│ ████████████████████████████████  │
│  Songs                          >  │
│  Podcasts                       >  │
│  Audiobooks                     >  │
│                                    │
├─────────────────────────────────────┤
│  🎵 Song Title - Artist       3:42 │  ← Now Playing mini bar (optional)
└─────────────────────────────────────┘
```

## Navigation Patterns

### List-Based Navigation (Core Pattern)

Everything is a list. Menus are lists. Albums are lists. Selecting drills into another list.

- **Chevron (>)**: Indicates item opens another list
- **No chevron**: Item is actionable (plays immediately)
- **Submenu transition**: Push from right (slide left)
- **Back transition**: Push from left (slide right)

### The Click Wheel Metaphor

Translate scroll wheel to:
- **Scroll gesture**: Move selection up/down through list
- **Center button (Enter)**: Select/play current item  
- **Menu button (Escape)**: Go back one level
- **Play/Pause**: Toggle playback without leaving current view

Keyboard shortcuts should map to these actions for desktop.

### Selection Behavior

- Selection is always visible (no invisible focus states)
- Selection bar spans full width minus small margins
- Scrolling keeps selection vertically centered when possible
- Wrap-around optional (first to last, last to first)

## Interface States

### List View
- Simple vertical list with optional right-aligned metadata
- Chevrons for drill-down items
- Optional thumbnail on left for media items (but only one shows detail)

### Detail View (Now Playing)
- Large thumbnail center or top
- Title, artist, album below
- Progress bar (thin, minimal)
- Time elapsed / remaining

### Video View
- Thumbnail becomes video player
- Controls overlay on interaction, fade on idle
- Title overlay at top edge

## Implementing in SwiftUI/AppKit

### Key Components

1. **SelectableList**: Custom list with full-width selection highlight
2. **NavigationStack**: Drill-down with push/pop animations
3. **NowPlayingBar**: Persistent mini player at bottom
4. **MediaPlayer**: WKWebView or native player with iPod-style overlay

### SwiftUI Selection Pattern

```swift
// Selection should be a blue bar, not default highlight
.listRowBackground(
    isSelected ? Color(hex: "3478F6") : Color.white
)
.foregroundColor(isSelected ? .white : .black)
```

### Animation Timing

- List scroll: Immediate, no momentum (click-wheel feel)
- View transitions: 0.25s ease-in-out
- Selection highlight: Instant (no fade)

## Do's and Don'ts

### Do
- Keep lists monochrome except selection highlight
- Use right-aligned metadata sparingly (duration, count)
- Make the selected item unmistakably obvious
- Show one thumbnail at a time (not a grid)
- Use hairline dividers between items

### Don't
- Add icons to every list item
- Use gradients or drop shadows
- Show multiple images simultaneously
- Add rounded corners to selection (it's a full-width bar)
- Include decorative elements

## Reference Screens

### Main Menu
```
Music
Videos
Photos
Podcasts
Extras
Settings
Shuffle Songs
Now Playing
```

### Music Submenu
```
Playlists
Artists
Albums
Songs
Podcasts
Genres
Composers
Audiobooks
```

### Album View
```
[Thumbnail]
Album Title
Artist Name
2005 • 12 Songs • 48:23

1. Track Name                    3:45
2. Another Track                 4:12
3. Third Track                   3:33
```

The interface is **deceptively simple**—but that simplicity requires discipline. Every element must earn its place.
