# Component entry template

Every shared component in `components.json` gets one entry in `README.md` under **Component manifest and entries**, written with these five headings in this order. The **Badge** entry there is the worked example.

The first four headings are the designer's. They are written without Swift, so a designer can read and change them, and a change to them is a design change the code then follows. Usage closes with one line for engineers that names the Swift type and its file.

Before writing a new entry, read the component's counterpart in Untitled UI first, then shadcn/ui, Radix Primitives, React Aria or Base UI where Untitled UI has none. Take its anatomy, states, keyboard and accessibility contract and how its API is split into parts. Never take its colours, type or spacing: those stay the app's own roles from `styles/mapping.md`. Name the reference in the entry.

Copy the block below, replace each bracketed line and delete any line that does not apply.

```markdown
#### [Component name, as in components.json]

[One sentence: what it is for. Then the tier: "Tier 1, a single component." or "Tier 2, a behaviour model and a Root with named slots." Then the reference it follows, such as "Follows Untitled UI's Badge."]

**Anatomy.** [The slots in drawing order, with the same names as the `slots` list in components.json, which are also the Figma layer names. For each slot: what it holds, whether it is optional, and the token roles it draws with.]

**Variants and sizes.** [Each axis by its property name with its values, the same values as components.json, which are the Figma variant property values. Say what each value changes, in token roles. Name the sizes, or say there is one size and why.]

**States.** [Each state the component draws: rest, hover, focused, pressed, selected, disabled, open or invalid. Say what changes in each, in token roles, and name the states it never takes.]

**Keyboard and accessibility.** [The WAI-ARIA pattern it maps to, or "none, static content". Each key and what it does. What VoiceOver reads, in order, and what it never reads. Where meaning could rest on a hue alone, what carries it instead.]

**Usage.** [When to use it. When to use another component instead, by name. One rule per line.]

Swift: `[SwiftType(arguments:)]` in `[file.swift]`.
```
