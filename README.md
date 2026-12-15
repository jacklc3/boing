# boing ✈️

*Never miss a connection. Boing notifies you when you're near your friends.*

## What is boing?

`boing` is a Flutter-based mobile app designed for frequent travelers who want an easier way to stay connected to their travel connections.

The app checks your approximate location and automatically sends you a notification if you happen to be within 25 km of one of your connections. It's built for travelers who want to serendipitously boing between friends while overseas.

## Core Features

* **Approximate, Private Location:** Uses coarse background location, rounded to about 1 km. Friends never see where you are, only that you are nearby.
* **Friend Connection System:** Easily add friends to your network via QR code scanning.
* **Serendipitous Notifications:** Get a push notification when you and a friend are near each other at the same time.
* **Secure User Accounts:** Powered by Firebase for authentication (including Google Sign-in) and secure data storage.

## Tech Stack

This project is built with Flutter and relies on a Firebase backend.

* **Framework:** Flutter
* **Backend:** Firebase (Authentication, Cloud Firestore, Cloud Functions, Cloud Messaging, Firebase Storage)

## Next Steps

This project is in active development. Here is the current roadmap:

- [x] Add notifications
- [ ] Add simple messaging
- [x] Add ability to disable notifications in certain places (i.e. one's hometown)