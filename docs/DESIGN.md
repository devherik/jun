# DESIGN.md: The River of Thoughts (Jun Design System)

> *"Jun is a river of thoughts, slowly flowing through a landscape—no heavy distractions, just focus."*

---

## 1. Visual Metaphor: The River Sanctuary

`Jun` is designed as a peaceful, uncluttered haven where non-technical individuals can converse with autonomous AI agents without cognitive overload, technical anxiety, or robotic jargon.

* **The Stream:** The message thread is not a chat "log" or a terminal console; it is a continuous stream of thoughts moving quietly down a valley.
* **The River Stones:** Cards, dialogs, and interactive elements take inspiration from smooth river pebbles: softened organic radii, matte natural surfaces, and gentle ambient depth.
* **The Atmosphere:** The palette evokes morning mist rising from alpine waters, pine-lined riverbanks, and calm stone. Contrast is achieved through typographic weight and natural tones, never garish artificial neons.

---

## 2. Color System: Water, Pine, Stone, and Mist

All color tokens are rooted in organic landscapes rather than synthetic SaaS tropes.

```
+--------------------------------------------------------------------------------+
| Canvas: Morning Mist         [#F7F8F6]  Soft, calming, anti-glare backdrop     |
| Surface: Polished Porcelain   [#FFFFFF]  Pure, uncluttered foreground cards     |
| Border: River Mist Hairline  [#E5E9E6]  1px whisper-thin separation            |
| Text Anchor: Deep Slate Bark [#1C211E]  Human, warm, high-contrast readability |
| Text River: Moss Zinc        [#5F6B64]  Gentle secondary descriptions & hints  |
| Text Faded: River Pebble     [#98A29B]  Quiet timestamps & subtle placeholders |
+--------------------------------------------------------------------------------+
| Primary Accent: Forest Pine  [#284B3D]  Grounded, reassuring primary actions   |
| Primary Light: Pine Dew      [#EBF2EE]  Selected tabs & subtle active states   |
| Charcoal Action: River Stone [#262A28]  High-emphasis tactile buttons          |
| Calm Signal: Warm Amber      [#D97706]  Gentle attention without alarm         |
| Calm Error: Muted Terracotta [#B91C1C]  Reassuring, non-threatening recovery   |
+--------------------------------------------------------------------------------+
```

### Prohibited Clichés
* ❌ **The Lavender Gradient Syndrome:** No purple/violet gradients (`#4F46E5`, `#818CF8`).
* ❌ **AI Sparkles:** No generic `Icons.auto_awesome` or magic-wand icons. Use organic, functional icons (leaf, river flow, pen, compass).
* ❌ **Glossy Blue Tech SaaS:** No saturated neon blues or cold corporate greys.

---

## 3. Typographic Hierarchy: Clarity & Breathing Room

Typography is warm, legible, and unhurried, giving each thought room to settle.

* **Primary Font Family:** Google Fonts `Inter` or `Plus Jakarta Sans`.
* **Line Heights:** Generous spacing (`1.55` to `1.65`) prevents visual fatigue during deep reading.
* **Optical Tracking:**
  * Titles: `-0.02em` for calm authority.
  * Body: `0.0em` with crisp letter definition.
  * Micro/Pill Labels: `+0.01em` for effortless legibility.
* **Scales:**
  * **Landscape Header:** 20px / Semi-bold (Deep Slate Bark `#1C211E`)
  * **Section Calm:** 16px / Semi-bold
  * **Thought Stream (Body):** 14.5px / Regular (Height: 1.6)
  * **Whisper Note:** 12px / Medium (Moss Zinc `#5F6B64`)
  * **Pebble Tag:** 11px / Medium (Uppercase or Sentence case, never shouted)

---

## 4. Tactile Geometry: Smooth River Stones (The 4px / 8px Scale)

Elements must feel organic and pleasant to touch, like smooth stones in a stream.

* **Outer Windows & Modals:** `16px` radius.
* **Message Containers & Trays:** `14px` radius.
* **Buttons & Interaction Cards:** `10px`–`12px` radius.
* **Chips & State Pills:** `999px` (Full river pebble shape).
* **Dividers:** `1px` thin hairline (`#E5E9E6`) or replaced entirely with deliberate negative space.
* **Shadows:** No harsh drop shadows. Ambient diffusion only:
  ```dart
  BoxShadow(
    color: Color(0x0A1C211E), // 4% opacity deep stone
    blurRadius: 16,
    offset: Offset(0, 4),
  )
  ```

---

## 5. Non-Developer Experience: Demystifying AI Agents

Technical sidecar mechanics must be translated into reassuring human language:

| Developer Jargon (Past) | Non-Developer Language (The River Metaphor) |
| :--- | :--- |
| `stdio MCP server disconnected` | *Connection to tool paused. Reconnecting peacefully...* |
| `tool_call: rag_search({"query": ...})` | *Gathering knowledge from your documents...* |
| `2145 tok · 1432ms` | *Balanced thought · 1.4s* (or hidden in a quiet detail popover) |
| `gemini-2.0-flash-exp` | *Fast & Responsive* |
| `gemini-2.5-pro` | *Deep & Reflective* |
| `WorkspaceEmptyState` (Dead icon) | *Welcome to Jun. Let your thoughts flow.* + Gentle suggestions |

---

## 6. Kinetic Rhythm: Flowing Water

* **Transitions:** Smooth, natural, unhurried (`Curves.easeOutCubic`, 220ms).
* **Hover Affordances:** Subtle background wash (`#F0F3F1`), not aggressive color flashing.
* **Tool Execution:** Instead of a jarring spinning cog, display a gentle breathing pulse or calm flowing wave indicator.
