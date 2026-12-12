## ✨ Features

* **Habitica Integration & 3D Physics:** Connect your Habitica account to spend gold and roll interactive, drag-and-throw 3D dice in a custom tray.
* **Tier 3 Dice (Obsidian & Neon):** Features custom Emission Masks (glowing neon pips on glossy black obsidian), dynamic stage dimming with vignette, floor-reflecting aura lights, and 3-phase emissive feedback (idle → charge → winning face pulse).
* **Tier 3 Progress Sidebar:** Every Tier 1 and Tier 2 roll charges a progress bar toward a free Tier 3 roll, complete with delayed fill animations, near-full pulsing alerts, Bezier energy particles, and dynamic audio cues.
* **Grid-Based Inventory:** Automatically saves rolled rewards to prevent data loss. Includes a clean square grid layout and an **Item Detail Panel** displaying full reward descriptions, Tier badges, and a redemption confirmation step.
* **Isolated Save Files:** Automatically separates development (`editor`) and production (`exported`) save data so personal progress stays safe during development.

## 🚀 Getting Started

### For Users (Windows)
1. Go to the **[Releases](../../releases)** page and download the latest `RestDice.exe` (or `.zip` archive).
2. Run `RestDice.exe` directly — no installation required.
3. Enter your Habitica **User ID** and **API Token** to sync your gold balance.

### For Developers
1. Clone the repository:
   ```bash
   git clone [https://github.com/](https://github.com/)<your-username>/RestDice.git
Open the project in Godot 4 (Forward+ or Mobile renderer recommended for full Glow/HDR effects).

Press F5 to run. Editor runs automatically use an isolated development save file (save_dev).

🛠️ Built With
Godot Engine 4

Habitica API

📄 License
This project is for personal use / MIT License (update as preferred).
