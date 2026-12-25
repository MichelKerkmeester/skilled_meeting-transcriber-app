---
title: "MUE-076 -- Google Calendar account"
description: "This scenario checks Google Calendar account for MUE-076: Settings lists the calendar accounts, connects Google and Microsoft accounts, keeps write consent off by default and offers the event editing controls."
version: 1.1.0.0
---

# MUE-076 -- Google Calendar account

---

## 1. OVERVIEW

This scenario checks the calendar account list and the connected-account actions in the **Calendars** section of Settings. It covers the account rows with their Show box and write consent, the Google and Microsoft connect buttons, the Microsoft Graph client id field and the upcoming event editing controls. The account reads need a configured Google OAuth file and a Microsoft Graph app registration, so their live sign-in stays an operator check.

---

## 2. SCENARIO CONTRACT

Needs: calendar-event, permission

Preconditions:
- Skilled Transcriber is installed and open.
- Calendar access is granted and at least one calendar exists in Calendar on this Mac.
- The fixture calendar event exists with a start five minutes from now and the link in its location field.
- **Only show events with a meeting link** is on.
- At least one connected view-only Google or Microsoft account is available for step 6. If none exists, mark step 6 `SKIP`.

- Feature ID: MUE-076
- Feature Name: Google Calendar account
- Scenario Objective: The **Calendars** section lists the calendars of this Mac by account, lists the connected Google and Microsoft account rows with their Show box and write consent, and offers the connect actions and the event editing controls.
- Exact Prompt: `I want to see my Google calendar meetings in Skilled Transcriber and I am looking for where to connect that account.`

### Exact Command Sequence

1. Open **Settings…** from the Skilled Transcriber menu and click the **Meetings** tab in the Settings page's section navigation.
2. Scroll to **Calendars** and read the **Calendars on this Mac** card.
3. Read the **Calendar accounts** card and the **Calendars on this Mac** card below it.
4. Read the **Connect Google** and **Connect Microsoft** buttons in the card header, then click the **Microsoft Graph setup** row to unfold the **Client ID** field with **Open app registrations** under it.
5. Type a test client id in the **Client ID** field and press Return, then look at the card header.
6. Clear one account's **Show** box and tick it again, then click **Allow editing** on a view-only account, read the consent card and click **Cancel**. Open it again and click **Continue to Google** or **Continue to Microsoft**, without waiting for provider consent.
7. Click **Manage accounts** and close System Settings, then click **Open Calendar**.
8. Click **Add event** at the top of the Calendars section with a writable target and type a title. Type an end earlier than the start and verify that **Add** is disabled with **The end must be after the start.** while the fields remain editable. Restore a valid end, clear the start time and type `25:00`, click the save button, click **Add end date**, then click **Cancel**. Open an event in the list under **Calendars on this Mac**, read it, click **Edit**, then **Cancel**.

### Expected Signals

- Step 2: the **Calendars on this Mac** card reads **Access granted** with a check icon.
- Step 3: the **Calendar accounts** card lists each connected account with a **Show** box, its address and provider, and **Can edit** with **Make view only** or **View only** with **Allow editing**, or reads **No accounts connected** when step 6 is `SKIP`. The **Microsoft Graph setup** row says **Configured** or **Not configured**, and **Add event** sits at the top of the section. The **Calendars on this Mac** card carries **Manage accounts** and **Open Calendar**, then the calendar groups with a tick on each included calendar, or a warning notice with **Allow access** or **Review access** while macOS access is off.
- Step 4: both connect buttons sit in the card header, and with an empty client id **Connect Microsoft** unfolds the setup row instead of starting a sign-in.
- Step 5: the setup row reads **Configured** (and the Client ID field's accessibility hint reads **Microsoft Graph is configured.**).
- Step 6: clearing **Show** hides that account's calendars without changing its editing state. **Allow editing** opens a card inside the row asking **Allow editing for** the address, naming the provider, with **Cancel** and the provider-named Continue button. Cancel leaves the account view only. Continue closes the card and turns on the app's local write-consent flag, so the row reads **Can edit** with **Make view only**. It does not open provider consent or request a new OAuth scope.
- Step 7: System Settings opens and then Calendar opens.
- Step 8: the form takes the place of both cards, each field has its label, the save button names the destination calendar, a typed time such as 14:30 keeps the date and counts without leaving its field, an end typed before the start turns **Add** off with **The end must be after the start.** while the fields remain editable, 25:00 keeps the form open with a notice and sends nothing, the date names its weekday, **Add end date** puts a second date beside the first, and Cancel brings the cards back unchanged. The event opens its details in place, and Edit is offered only where editing is allowed.

### Evidence

The verdict and one line of reason. Copy no transcript, note text, name or key.

### Pass/Fail Criteria

- PASS when the calendars of this Mac are listed by account, the account card shows the connected account rows with their Show box and write consent, the Microsoft Graph client id state follows the field and the connect and event controls are present.
- FAIL when the **Calendars** section lists no calendar while Calendar shows one, the connected account rows miss their Show box or consent control, the card never shows its not-configured state with an empty client id, or the connect or event editing controls are missing.

### Failure Triage

1. Check that the **Calendars on this Mac** card reads **Access granted**. Without it the card shows a warning notice with **Allow access** or **Review access** and the calendar list is not drawn.
2. Check that the calendars are enabled in Calendar itself. A disabled calendar never reaches Skilled Transcriber.
3. Quit and reopen Skilled Transcriber, then open **Calendars** again. The list is read each time the pane appears, so one slow read can leave **Loading calendars…** behind.

---

## 3. TEST EXECUTION

- Run: do the numbered steps of the Exact Command Sequence once in order. Then judge them by the Pass/Fail Criteria.
- Skip: record `SKIP` when a precondition is missing and name that blocker, for example Skilled Transcriber has no Calendar access.
- Undo: clear the test client id from the **Client ID** field, restore the account Show box and consent, delete the fixture calendar event and close System Settings and Calendar if you left them open.

---

## 4. SOURCE FILES

| File | Role |
|---|---|
| [`manual-testing-playbook.md`](../manual-testing-playbook.md) | Root playbook with the fixtures and the run rules |
| [`meeting-detection/google-calendar-account.md`](../../feature-catalog/meeting-detection/google-calendar-account.md) | Feature catalog entry with the behavior, the source files and the tests |

---

## 5. SOURCE METADATA

- Group: Meeting detection
- Playbook ID: MUE-076
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `meeting-detection/google-calendar-account.md`
