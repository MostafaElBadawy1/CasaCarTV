# VeloTV redesign

Approved 30 December 2026.

**Why:** the app looked cheap, web pages on the car screen could not be typed into, two installed copies caused confusion in CarPlay, and the code was hard to navigate.

**Decisions**
- One app. It keeps the ID `com.mostafa.CarStreamTV.CarPlay`, which holds the CarPlay permission and the saved data.
- Tabs: Home, Live, Library, Web, Settings. Home shows search, continue, channels, websites, saved titles and recent.
- Charcoal, off-white and one amber accent, in light and dark.
- The phone types into the page on the car screen. Order: selected field, the site's own search, the page's search box. Password fields are refused.
- Layers: `App`, `Presentation`, `Domain`, `Data`, `DI`, `DesignSystem`. `AppContainer` builds every shared object.

**Approaches considered for typing:** moving the page back to the phone to type (interrupts the car screen), or an on-screen keyboard in the car (CarPlay gives the window no keyboard). Typing from the phone's remote was chosen.

**Not included:** Arabic and right-to-left, iPad layouts, a separate networking package.
