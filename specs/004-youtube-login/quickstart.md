# Quickstart: YouTube Account Login

**Branch**: `004-youtube-login` | **Date**: 2026-01-22

## Prerequisites

### 1. Google Cloud Console Setup

Before testing, you need OAuth credentials:

1. Go to [Google Cloud Console](https://console.cloud.google.com/)
2. Create or select a project
3. Enable **YouTube Data API v3**:
   - APIs & Services → Library → Search "YouTube Data API v3" → Enable
4. Create OAuth 2.0 credentials:
   - APIs & Services → Credentials → Create Credentials → OAuth client ID
   - Application type: **iOS**
   - Bundle ID: `com.tubepod.app` (or your bundle ID)
   - Download JSON (note the `client_id`)
5. Configure OAuth consent screen:
   - User Type: External
   - App name: TubePod
   - Scopes: Add `youtube.readonly`, `openid`, `email`, `profile`
   - Test users: Add your Google account email

### 2. App Configuration

Add your OAuth Client ID to the app using **BOTH** of these methods:

**Step 1**: Set environment variables in Xcode
1. In Xcode, go to Product → Scheme → Edit Scheme
2. Select "Run" on the left, then "Arguments" tab
3. Under "Environment Variables", add:
   - Name: `GOOGLE_CLIENT_ID`
   - Value: `your-client-id.apps.googleusercontent.com` (your full client ID)
   - Name: `GOOGLE_CLIENT_SECRET`
   - Value: Your client secret from Google Cloud Console (found in the downloaded JSON)

**Step 2**: Set reversed client ID in build settings
1. Open `Config/Shared.xcconfig`
2. Find the line `GOOGLE_REVERSED_CLIENT_ID = ...`
3. Replace with your reversed client ID:
   ```
   GOOGLE_REVERSED_CLIENT_ID = com.googleusercontent.apps.YOUR_CLIENT_ID_PREFIX
   ```

   **Example**: If your client ID is `123456789-abcdefg.apps.googleusercontent.com`:
   - The prefix is `123456789-abcdefg`
   - Set: `GOOGLE_REVERSED_CLIENT_ID = com.googleusercontent.apps.123456789-abcdefg`

### 3. URL Scheme (Auto-configured)

The URL scheme in `TubePod/Info.plist` uses the `$(GOOGLE_REVERSED_CLIENT_ID)` build variable, which you set in Step 2 above. No manual Info.plist editing required.

---

## Build & Run

```bash
# From repository root
cd /Users/hoff/Documents/tubepod

# Open in Xcode
open TubePod.xcworkspace

# Or build from command line
xcodebuild -workspace TubePod.xcworkspace \
  -scheme TubePod \
  -configuration Debug \
  -destination 'platform=macOS' \
  build
```

---

## Manual Test Plan

### Test 1: UI Elements Present (Pre-Auth)

**Steps**:
1. Launch TubePod
2. Observe title bar area
3. Observe area below title bar

**Expected**:
- [ ] YouTube icon visible in title bar (right side)
- [ ] YouTube icon appears grayed out / signed-out state
- [ ] Segmented control visible with "Trending" and "Subscriptions"
- [ ] "Trending" is selected by default
- [ ] "Subscriptions" appears disabled (grayed out)
- [ ] Trending videos load and display

---

### Test 2: Sign-In Flow

**Steps**:
1. Click YouTube icon in title bar
2. Observe sign-in flow

**Expected**:
- [ ] System browser sheet appears (ASWebAuthenticationSession)
- [ ] Google sign-in page loads
- [ ] Can enter Google credentials
- [ ] Permission screen shows requested scopes (YouTube read-only)
- [ ] After granting permission, browser closes
- [ ] App returns to foreground
- [ ] YouTube icon changes to signed-in state (colored, possibly with avatar)
- [ ] "Subscriptions" segment becomes enabled

---

### Test 3: Sign-In Cancellation

**Steps**:
1. While signed out, click YouTube icon
2. When browser appears, close it without signing in

**Expected**:
- [ ] App handles cancellation gracefully
- [ ] No error shown to user
- [ ] Remains signed out
- [ ] Can retry sign-in

---

### Test 4: View Subscription Feed

**Steps**:
1. Sign in (complete Test 2)
2. Click "Subscriptions" segment

**Expected**:
- [ ] Segment selection changes to "Subscriptions"
- [ ] Loading indicator appears
- [ ] Videos from subscribed channels load
- [ ] Videos sorted by publish date (newest first)
- [ ] Each video shows: title, channel name, duration, relative date
- [ ] Can scroll through list
- [ ] Can click video to play

---

### Test 5: Switch Between Feeds

**Steps**:
1. While signed in, switch between Trending and Subscriptions multiple times

**Expected**:
- [ ] Feed switches without delay (cached data)
- [ ] Each feed maintains scroll position
- [ ] Selection state persists correctly
- [ ] No duplicate API calls for cached data

---

### Test 6: Sign-Out Flow

**Steps**:
1. While signed in, click YouTube icon
2. Click "Sign Out" in dropdown menu

**Expected**:
- [ ] Confirmation not required (per spec: immediate sign-out)
- [ ] YouTube icon returns to signed-out state
- [ ] "Subscriptions" segment becomes disabled
- [ ] If on Subscriptions, auto-switches to Trending
- [ ] Subscription data cleared

---

### Test 7: Persistence Across App Restart

**Steps**:
1. Sign in
2. Quit app completely (Cmd+Q)
3. Relaunch app

**Expected**:
- [ ] App remembers signed-in state
- [ ] YouTube icon shows signed-in state
- [ ] "Subscriptions" segment is enabled
- [ ] User name/avatar restored (if displayed)
- [ ] Clicking Subscriptions loads feed without re-auth

---

### Test 8: Token Refresh

**Steps**:
1. Sign in
2. Wait or simulate token expiry (~1 hour)
3. Attempt to load subscription feed

**Expected**:
- [ ] Token refreshes automatically (no user interaction)
- [ ] Feed loads successfully
- [ ] No sign-in prompt shown

---

### Test 9: Network Error Handling

**Steps**:
1. Sign in
2. Disable network (Wi-Fi off)
3. Switch to Subscriptions
4. Re-enable network
5. Tap retry

**Expected**:
- [ ] Shows error message (not crash)
- [ ] Offers retry option
- [ ] On retry with network, feed loads

---

### Test 10: Trending Videos (Signed Out Default)

**Steps**:
1. Fresh app launch (signed out)
2. Observe video list

**Expected**:
- [ ] Trending videos load automatically
- [ ] Shows ~100 videos (or configured max)
- [ ] Videos are YouTube's actual trending content
- [ ] Can play videos without signing in

---

## Troubleshooting

### Sign-in window opens but callback doesn't work / browser hangs

- **Most common cause**: `GOOGLE_REVERSED_CLIENT_ID` not set correctly
- Verify `Config/Shared.xcconfig` has the correct reversed client ID
- The format must be: `com.googleusercontent.apps.{CLIENT_ID_PREFIX}`
- Rebuild the app after changing xcconfig settings

### Sign-in window doesn't appear

- Check Console.app for ASWebAuthenticationSession errors
- Ensure not running in sandbox that blocks authentication

### "Invalid client" error

- Verify `GOOGLE_CLIENT_ID` environment variable matches Google Cloud Console
- Ensure OAuth client type is "iOS" (not "Web application" or "Desktop")
- Check bundle ID in Google Console matches `com.tubepod.app`

### "Access denied" error

- User needs to be added to test users in consent screen (if app not verified)
- Check requested scopes match consent screen configuration

### "redirect_uri_mismatch" error

- The redirect URI is calculated from your client ID
- Ensure `GOOGLE_REVERSED_CLIENT_ID` exactly matches the reversed form of your client ID
- Google iOS OAuth expects: `com.googleusercontent.apps.{PREFIX}:/oauth2callback`

### Feed shows 0 subscriptions

- User may have no YouTube subscriptions
- Verify youtube.readonly scope was granted
- Check API quota in Google Cloud Console

### 403 Quota Exceeded

- YouTube Data API has 10,000 units/day limit
- Wait until midnight Pacific time for reset
- Reduce refresh frequency

---

## Performance Targets

| Metric | Target | How to Verify |
|--------|--------|---------------|
| Sign-in flow | < 30 seconds | Time from click to signed-in |
| Feed load | < 3 seconds | Time from segment tap to videos |
| UI responsiveness | 60 fps | Check for jank during scroll |
| Input response | < 100ms | Click to visual feedback |

---

## Debug Tools

### View OAuth State

```swift
// In debug console (lldb)
po AuthService.shared.authState
```

### Clear Keychain (for testing)

```swift
// Reset auth state
try? KeychainService.shared.clearTokens()
```

### API Request Logging

Enable network logging in debug builds:
```swift
#if DEBUG
URLSession.shared.configuration.protocolClasses?.insert(NetworkLogger.self, at: 0)
#endif
```

---

## Checklist Summary

- [ ] Google Cloud Console configured
- [ ] OAuth Client ID added to app
- [ ] URL scheme registered
- [ ] App builds without errors
- [ ] All 10 manual tests pass
- [ ] Performance targets met
