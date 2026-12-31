# Getting the app onto your iPhone

You do this once. No Mac needed.

1. Join the Apple Developer Program at https://developer.apple.com/programs/enroll/ (paid yearly).
2. Register the app's ID at https://developer.apple.com/account/resources/identifiers/list: click +, choose App IDs, then App. Use the bundle ID `com.quanpaul.namethattune`. Open the **App Services** tab and tick **MusicKit**, then register.
3. In App Store Connect (https://appstoreconnect.apple.com/apps) click +, New App, iOS, and pick that bundle ID.
4. In App Store Connect, open Users and Access, Integrations, App Store Connect API. Make a key with the **Admin** role and download the `.p8` file. Apple lets you download it only once.
5. In GitHub, open this repository's Settings, Secrets and variables, Actions, and add four secrets. Never put these in a file or a chat message.
   - `APPLE_TEAM_ID`: from https://developer.apple.com/account under Membership details
   - `ASC_KEY_ID`: shown next to the key
   - `ASC_ISSUER_ID`: shown above the list of keys
   - `ASC_KEY_P8`: the whole text of the `.p8` file
6. In GitHub, open Actions, **Send to TestFlight**, Run workflow.
7. Install TestFlight from the App Store on your iPhone. In App Store Connect, open the app's TestFlight tab and add yourself as an internal tester.
