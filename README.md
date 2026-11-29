# Blacklisted: Forever

[Download the latest release](https://github.com/borba420/BlacklistForever/releases/latest) · [Report an issue](https://github.com/borba420/BlacklistForever/issues) · [Release and CurseForge setup](RELEASE.md)

A standalone personal blacklist for World of Warcraft: Forever, targeting interface `16001`. No libraries or Raid Mana Forever installation required.

Version 0.3.0 adds a custom painted ledger emblem, warmer header lighting and brass accents, inset list/chat panels, clearly bordered name and reason fields, and amber outlines while editing. The same artwork identifies the main window, warning popup, and minimap launcher. Existing saved entries and settings are preserved.

Version 0.4.0 adds character selection in every chat tab: choose a person from the left-hand list to read their saved chat and add them directly through the blacklist editor on the right. Existing saved transcripts are migrated automatically.

Development previews of the main window, chat, alerts, and empty state were reviewed using the actual Lua frame geometry. Fonts and scrollbars still require an in-game check. The art ships as a small, alpha-enabled TGA texture supported by the game; no new runtime dependencies are required.

## Install

Copy the **BlacklistForever** folder into `_classic_beta_/Interface/AddOns/` (or your Forever client's `Interface/AddOns/` directory). The resulting path must be `Interface/AddOns/BlacklistForever/BlacklistForever.toc`. Enable **Blacklisted: Forever** in the AddOns menu, then log in or reload.

Open with `/blacklist` or `/blf`. Drag the window by its background to move it; its position is remembered. Escape closes the main window.

The minimap book button opens/closes the window with left-click; right-click opens your saved blacklist. Drag it around the minimap to move it. `/blf minimap hide` hides it, `/blf minimap show` restores it, and `/blf minimap` toggles it. Its visibility and position are saved.

When Leatrix Plus (or another addon) supplies LibDataBroker and LibDBIcon, Blacklisted: Forever registers a standard `BlacklistForever` launcher, allowing Leatrix's minimap button collector to manage it. Optional load ordering lets Leatrix load first. No additional library installation is required: without these shared libraries, a native minimap button is used. A later library load replaces that fallback. The fallback stops repositioning itself when a collector reparents it. In Leatrix's combined-button mode, look for the book icon in its button bag rather than on the minimap edge.

## Use

1. Open **Group** to select a current party or raid member, or **Last group** to select someone from your previous group. The previous group includes members who left before you did.
2. Select their full name, enter a reason in the panel on the right, and click **Add to blacklist**. Quick reason buttons append common notes. You can also type a full name manually or click **Use target** when targeting a player. Use the full first-name/surname identity shown by the addon; a first name alone will not match a player with a surname.
3. **Blacklist** lists saved entries. Search by name or reason in any player tab. Selected rows are highlighted; existing entries show **Update reason**. Removal needs a second confirmation click. **Share warning** works for every saved entry, including absent players: it opens the full warning selected for Ctrl+C, ready to paste anywhere. **Copy warning text** selects it again if needed. When you are grouped, **Prepare group chat** opens `/p`, `/raid`, or `/i` with a chat-length warning; the blacklisted player does not need to be in that group. When solo, you can still copy the text. Use **New / clear selection** to start another entry. Tab moves between the name and reason fields; Enter in the name field moves to the reason. Use the mouse wheel or the page buttons to browse long player lists.
4. When a blacklisted player joins your group, a private popup and a local chat message show their name and reason. **Prepare group warning** opens your chat box with the warning and `/p` for a party, `/raid` for a raid, or `/i` for an instance group. Review the message and press Enter to send it yourself. Preparing a warning does not send it. If you have left the group, it opens the copyable warning instead. **Dismiss / Next** handles each queued warning.
5. **Party chat**, **Instance chat**, and **Whispers** list characters on the left. Select someone to see their messages and populate the blacklist editor, then enter a reason and click **Add to blacklist** without leaving the tab. Whisper conversations include both incoming messages and outgoing messages marked **To**. Party and instance filters show messages from the selected person; **All messages** restores the entire channel for context. Search filters the character list, and the page buttons browse it. Your own character is omitted from the participant list.
6. Click **Select all / Copy**, then press Ctrl+C and paste elsewhere, or select individual passages in the transcript. Incoming messages do not interrupt your selection while the transcript has focus; press Escape to resume updates. Use the scrollbar for long logs. **Clear conversation** deletes only the selected person's messages in this channel; **Clear this chat** in the All messages view deletes the entire tab's history. Both require a second confirmation click. Selecting another character or changing tabs cancels that confirmation.

Entries, reasons, group history, and up to 300 messages per chat tab survive logout/reload through SavedVariables. **Clear this chat** erases only the selected transcript. These are account-wide records within the same WoW installation, so whispers seen on different characters share that history. The addon records messages only while enabled; it cannot recover earlier chat. Raid chat and Battle.net whispers are not captured.

Forever may restrict access to names or chat during protected gameplay. Restricted text is skipped. Group warnings are prepared as ordinary player chat rather than sent through the restricted addon chat API. The client still controls whether your manual message can be sent. If opening chat fails, the prepared command is printed locally. Warning text is capped at 255 bytes; the saved reason can be longer. Matching uses the full displayed name; renamed characters are not automatically linked.

## Verification

From the repository root:

```powershell
npx --yes luaparse BlacklistForever.lua > $null
npx --yes --package fengari-node-cli fengari tests/blacklist-smoke.lua
```

The mocked tests cover surname collisions, reasons, roster-event deduplication, rejoining, previous-group history, separate transcripts, outgoing whispers, secret values, log caps, draft routing during addon chat restrictions, modern/legacy chat APIs, message length, and reload persistence. They also verify that warning actions never call the automatic send API, and cover minimap clicks, visibility, saved drag position, square-map placement, shared-library registration, late library loading, and collector reparenting. They do not verify the actual game UI, Leatrix's live button bag, or server acceptance of manually submitted chat.

Before regular use, enable `/console scriptErrors 1` and check in Forever:

- Open each tab, select a player, save/edit/remove a reason, paginate, and copy a multiline transcript.
- Select a whisper counterpart, confirm both directions appear, then add their reason without leaving the tab. Repeat for party and instance senders. Check that clearing one conversation preserves other characters' messages and that older saved logs remain readable after upgrading.
- Blacklist a grouped player; confirm the popup shows their reason and **Prepare group warning** fills chat without sending. Press Enter and verify one message goes to the correct group.
- Dismiss multiple queued players and confirm ordinary roster updates do not repeat warnings.
- Leave a group after another member leaves; confirm both remain selectable in **Last group**.
- Rejoin a blacklisted player, reload while grouped, then log out and leave while offline; verify history and warnings.
- Test party/instance/whisper capture and manual warning sends inside and outside restricted gameplay.
- With Leatrix Plus enabled, check that the book icon opens the window from its combined-button bag, follows hide/show settings, and does not produce a duplicate icon after reload. Also test without Leatrix to verify the standalone minimap button.
