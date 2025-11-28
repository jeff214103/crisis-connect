# Crisis Connect

**Crisis Connect** is a Flutter web application designed to help users quickly communicate their status ("I am Safe" or "I Need Help") to multiple emergency contacts during a crisis.

## Purpose
This project was inspired by the tragic fire incidents in Hong Kong, where communication networks were congested, and individuals struggled to inform their loved ones of their safety. Crisis Connect aims to solve this by providing a simple, resilient tool that:
1.  **Locates you**: Automatically fetches your GPS coordinates and resolves them to a human-readable address.
2.  **Broadcasts status**: Sends pre-configured messages to multiple recipients across various channels (SMS, WhatsApp, Email, etc.) simultaneously.
3.  **Persists**: Once a signal is triggered, the app **always** attempts to send the message. It enters a persistent loop, retrying indefinitely until the message is successfully sent or the user explicitly stops it. This ensures that even with spotty reception, the signal has the highest chance of getting out.

## Design Concepts
*   **Minimalist & Somber**: The design is intentionally minimal and low-profile, reflecting the gravity of emergency situations. Drawing parallels to tragedies like the HK fire incident or 9/11, the aesthetic is kept serious and respectful. It avoids unnecessary distractions, focusing solely on the critical task at hand.
*   **Functional Contrast**: While the mood is somber, the interface uses high-contrast colors (Green for Safe, Red for Help) strictly for functional visibility. This ensures that in a chaotic, smoke-filled, or low-light environment, the critical actions are unmistakable.
*   **Glassmorphism**: Uses semi-transparent elements to create a modern, layered interface that remains unobtrusive.
*   **Frictionless UX**:
    *   **Big Buttons**: The emergency screen features massive, distinct buttons to minimize errors under stress.
    *   **Auto-Location**: Location is fetched and verified during setup to ensure readiness.
    *   **Wakelock**: The app keeps the screen awake during the emergency reporting loop to prevent the device from sleeping.

## How to Use
1.  **Initial Setup**:
    *   Open the app.
    *   **Grant Location Permission**: The app needs this to send your coordinates.
    *   **Verify Location**: Ensure the app can resolve your address correctly.
    *   **Enter Your Name**: So recipients know who is messaging.
    *   **Add Recipients**: Add people you want to notify (e.g., "Mom", "Partner").
    *   **Add Channels**: For each recipient, add multiple contact methods (Phone for SMS/WhatsApp, Email, etc.).
    *   Click **SAVE AND CONTINUE**.

2.  **In an Emergency**:
    *   **I AM SAFE**: Tap the green button. The app will immediately start sending "I am Safe" messages with your location to all contacts.
    *   **I NEED HELP**: Tap the red button. You can optionally add a specific message (e.g., "Trapped", "Injured"). The app will broadcast a distress signal with your location.

3.  **Status & Stopping**:
    *   The app shows a pulsing indicator and a log of actions (e.g., "Sending to Mom...").
    *   It will cycle through all contacts and retry periodically.
    *   Tap **STOP SENDING** to end the broadcast.

## TODO
*   [ ] **One click sending all request through different channels**: Currently, the app uses `url_launcher` to open the native apps (SMS app, WhatsApp, Email client) on the user's device. This relies on the device's ability to handle multiple URL launches and may require user interaction for each send (especially on iOS or strict browsers).
    *   **Goal**: Implement a backend service (e.g., Twilio, Firebase Cloud Functions) or a more unified client-side approach to send messages silently in the background without opening multiple apps.
    *   **Resilience Check**: Investigate if the "one click" action can guarantee message delivery even if the browser is closed immediately after the interaction (e.g., using Service Workers or Background Fetch).

### Code Modification Pointer
To implement the "One click sending" improvement or modify the sending behavior, focus on these files:

1.  **`lib/screens/emergency_screen.dart`**:
    *   Look for the `_startReporting` method. This contains the `while` loop that iterates through recipients and triggers the sends.
    *   Specifically, the loop inside `_startReporting` calls `_messageService.sendMessage`.

2.  **`lib/services/message_service.dart`**:
    *   This file handles the construction of URIs (`sms:`, `mailto:`, `https://wa.me`) and calls `launchUrl`.
    *   To switch to a backend-based sending approach, you would replace the `launchUrl` logic here with HTTP calls to your API.
