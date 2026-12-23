# Moonhigh

A dark, single-user iPhone planner for iOS 17 and later. No server or app account. Uses SwiftUI, App Intents and UserNotifications.

## Run on your phone

1. Download or clone this repository on a Mac. Open Moonhigh.xcodeproj in Xcode 16 or newer.
2. Select the Moonhigh scheme. Choose an iPhone simulator and press Run to try it without device signing.
3. For a physical iPhone, sign into Xcode with your Apple account. In the Moonhigh target under Signing & Capabilities, choose your team and use a unique bundle ID. Leave automatic signing enabled. Keep using the same ID for updates.
4. Connect and trust your iPhone, select it as the destination, follow any Developer Mode prompts and press Run. Allow notifications when setting a reminder. Check Siri is enabled if you want voice capture.

## A day in Moonhigh

- Choose a day, press **Add task**, and leave the reminder off for an all-day item. Set **Repeat every day** for a routine starting on that date. Tap the circle to complete or undo. Tap the title to edit, skip a single day or delete. Routine edits affect all dates. Deleting a routine removes its entire history.
- Under **Journal**, press **New entry**. Pick Note, Meeting, Learning or Song, then save. The selected day is the journal page. The time shown is when you actually saved it. Search covers every day and category. Tap an entry to see the edit timestamp.
- Say **“Siri, journal in Moonhigh”** and dictate when prompted. If Siri cannot match the phrase, open Shortcuts, find Moonhigh and run Add to Today's Journal. Unlock if prompted.
- In Settings set a nickname, enable an optional daily journal prompt and send a test alert. Turn off private previews to display task titles and custom messages in alerts. Your system preview, Focus and notification settings still apply.
- The app queues up to 60 nearest task alerts and refreshes when active or edited. Open it regularly, especially when using many routines. A checked or skipped occurrence is left out. Past alert times are not replayed.

## Data

Moonhigh stores tasks and notes in a protected local document. Device backups may include app data. There is no in-app sync. Deleting the app can remove entries. The repository is public. Keep real notes, credentials and signing material out of commits. Follow your employer’s rules for work notes.

## Validation

Run Product → Test on a disposable iPhone simulator. UI tests reset a separate data file. Use a simulator for notification tests to avoid changing your personal notification queue. See [GitHub Actions](https://github.com/sainiswayam-9/moonhigh/actions) for actual outcomes.

### Physical iPhone checks

- Allow alerts. Send the five-second test with the app open, then again with the phone locked. Verify the banner and sound with Focus and Silent Mode off.
- Set a reminder a few minutes ahead. Check the private preview, tap through to the right day, then repeat with custom text enabled. Reschedule it, complete it, undo and delete it. Confirm no stale notifications arrive.
- Deny notifications in Settings and verify tasks still save. Re-enable and confirm the queue refreshes. Check the evening prompt opens Journal.
- Ask Siri to journal with the app closed, dictate a unique sentence and confirm exactly one timestamped entry after relaunch. Cancel a second dictation and verify nothing is saved.
- Check a routine across midnight, then edit a previous journal page. Verify timestamps, large text, VoiceOver and keyboard dismissal on your device.
