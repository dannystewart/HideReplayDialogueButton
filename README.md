# Hide Replay Dialogue Button

An ESO addon that hides the **Replay Dialogue** button that appears under NPC dialogue/interact windows.

It works by hiding the control and also collapses its size to avoid leaving an empty gap. It only hides UI controls; it does not modify quest/dialogue logic.

It's designed to be resilient across ZOS UI changes by scanning the interact window control tree. It does not depend on any external libraries.

If you need debug logging in the chat for some reason, you can use `/hrdbdebug`.

## Troubleshooting (if it breaks after updates)

If the button shows back up, toggle debug logging with `/hrdbdebug` and reopen a dialogue. If you see "Scanning for replay controls" but the hidden total stays 0, the control or label might no longer contain the word "replay" in its name/text. In that case, the fastest fix is to identify the control name and add it to the knownNames list in `HideReplayDialogueButton.lua`.

### Control-name discovery options

To find the control name, you can install a UI inspector addon (zgoo is common) and inspect the Replay Dialogue button control, or else search your installed game UI sources for "Replay" under `The Elder Scrolls Online\game\client\EsoUI\`
