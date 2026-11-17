# VendorFilter

A World of Warcraft: Forever addon that adds a search box to the vendor window. Type part of an item name and only the matching items are shown.

## Usage

- Open any vendor. The **Filter items** box is in the top-right corner of the Merchant tab.
- Type part of an item name. Upper and lower case don't matter, and the text is matched literally, so `potion` shows "Healing Potion" and "Minor Mana Potion".
- The pages are rebuilt from the matches. If 12 items match, you get two pages.
- Clicking, buying, buying stacks, tooltips and items that cost tokens or currency all work as usual.
- The filter clears when you close the vendor.

## Test checklist

When you open a vendor, a checklist appears beside the window listing what to try. Each check is marked `[here]` if the open vendor can test it, or `[n/a]` if you need a different vendor. Tick **Never show again** to turn it off, and type `/vendorfilter checklist` to bring it back.

## Install

Copy or symlink this folder into `World of Warcraft/_forever_/Interface/AddOns/VendorFilter`, then restart the game.

## Compatibility

Interface `16001` (WoW Forever). It hooks Blizzard's merchant frame without replacing any Blizzard functions, so it shouldn't cause "action blocked" errors.
