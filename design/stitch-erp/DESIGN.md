---
name: Executive Precision
colors:
  surface: '#f8f9ff'
  surface-dim: '#cbdbf5'
  surface-bright: '#f8f9ff'
  surface-container-lowest: '#ffffff'
  surface-container-low: '#eff4ff'
  surface-container: '#e5eeff'
  surface-container-high: '#dce9ff'
  surface-container-highest: '#d3e4fe'
  on-surface: '#0b1c30'
  on-surface-variant: '#45464d'
  inverse-surface: '#213145'
  inverse-on-surface: '#eaf1ff'
  outline: '#76777d'
  outline-variant: '#c6c6cd'
  surface-tint: '#565e74'
  primary: '#000000'
  on-primary: '#ffffff'
  primary-container: '#131b2e'
  on-primary-container: '#7c839b'
  inverse-primary: '#bec6e0'
  secondary: '#0051d5'
  on-secondary: '#ffffff'
  secondary-container: '#316bf3'
  on-secondary-container: '#fefcff'
  tertiary: '#000000'
  on-tertiary: '#ffffff'
  tertiary-container: '#002113'
  on-tertiary-container: '#009668'
  error: '#ba1a1a'
  on-error: '#ffffff'
  error-container: '#ffdad6'
  on-error-container: '#93000a'
  primary-fixed: '#dae2fd'
  primary-fixed-dim: '#bec6e0'
  on-primary-fixed: '#131b2e'
  on-primary-fixed-variant: '#3f465c'
  secondary-fixed: '#dbe1ff'
  secondary-fixed-dim: '#b4c5ff'
  on-secondary-fixed: '#00174b'
  on-secondary-fixed-variant: '#003ea8'
  tertiary-fixed: '#6ffbbe'
  tertiary-fixed-dim: '#4edea3'
  on-tertiary-fixed: '#002113'
  on-tertiary-fixed-variant: '#005236'
  background: '#f8f9ff'
  on-background: '#0b1c30'
  surface-variant: '#d3e4fe'
typography:
  display-lg:
    fontFamily: Inter
    fontSize: 36px
    fontWeight: '700'
    lineHeight: 44px
    letterSpacing: -0.025em
  display-md:
    fontFamily: Inter
    fontSize: 30px
    fontWeight: '600'
    lineHeight: 38px
    letterSpacing: -0.02em
  headline-lg:
    fontFamily: Inter
    fontSize: 24px
    fontWeight: '600'
    lineHeight: 32px
    letterSpacing: -0.02em
  headline-lg-mobile:
    fontFamily: Inter
    fontSize: 20px
    fontWeight: '600'
    lineHeight: 28px
    letterSpacing: -0.01em
  headline-md:
    fontFamily: Inter
    fontSize: 18px
    fontWeight: '600'
    lineHeight: 26px
    letterSpacing: -0.01em
  headline-sm:
    fontFamily: Inter
    fontSize: 16px
    fontWeight: '600'
    lineHeight: 24px
  body-lg:
    fontFamily: Inter
    fontSize: 15px
    fontWeight: '400'
    lineHeight: 24px
  body-md:
    fontFamily: Inter
    fontSize: 14px
    fontWeight: '400'
    lineHeight: 20px
  body-sm:
    fontFamily: Inter
    fontSize: 13px
    fontWeight: '400'
    lineHeight: 18px
  label-md:
    fontFamily: Inter
    fontSize: 12px
    fontWeight: '600'
    lineHeight: 16px
    letterSpacing: 0.025em
  label-sm:
    fontFamily: Inter
    fontSize: 11px
    fontWeight: '500'
    lineHeight: 14px
    letterSpacing: 0.03em
  numeric-table:
    fontFamily: Inter
    fontSize: 13px
    fontWeight: '500'
    lineHeight: 18px
    letterSpacing: -0.01em
rounded:
  sm: 0.125rem
  DEFAULT: 0.25rem
  md: 0.375rem
  lg: 0.5rem
  xl: 0.75rem
  full: 9999px
spacing:
  gutter: 1.5rem
  gutter-desktop: 1.5rem
  gutter-tablet: 1rem
  gutter-mobile: 0.75rem
  margin: 2rem
  margin-desktop: 2rem
  margin-tablet: 1.25rem
  margin-mobile: 1rem
  space-xs: 0.25rem
  space-sm: 0.5rem
  space-md: 0.75rem
  space-lg: 1.25rem
  space-xl: 2rem
---

## Brand & Style

This design system is tailored for premier enterprise resource planning (ERP) platforms where mission-critical operations, massive data streams, and executive decision-making intersect. The brand identity radiates quiet authority, operational clarity, and engineered reliability.

### Target Audience & Emotional Intent
- **Audience:** C-suite leaders, operations directors, supply chain controllers, and enterprise analysts navigating dense financial and resource metrics.
- **Impression:** Sovereign, methodical, and calm under high-pressure workflows. The interface must inspire unquestioned confidence by prioritizing content clarity, structural precision, and zero visual clutter.

### Design Aesthetic
The aesthetic balances **Modern Corporate Precision** with subtle **Tonal Architectural Layering**:
- Monolithic data structures framed with hair-thin, low-contrast borders.
- Strict density controls supporting large datasets without inducing cognitive fatigue.
- Intentional accents reserved purely for focus states, vital actions, and status validation.

## Colors

The color architecture is built around functional hierarchy, segregating structural chrome, contextual interaction, and systemic operational statuses.

### Role Assignments
- **Primary (`#0F172A`, `#1E293B`):** Deep Navy represents structural anchor points: headers, persistent sidebars, authoritative typography, and heavy interactive anchors.
- **Secondary / Accent (`#2563EB`, `#3B82F6`):** Enterprise Royal Blue highlights interactive triggers, active navigation markers, keyboard focuses, and critical confirmation states.
- **Tertiary / Success (`#10B981`):** Emerald verifies reconciled ledgers, operational parity, and completed pipelines.
- **Warning (`#F59E0B`):** Amber signals capacity thresholds, pending approvals, and ledger discrepancies.
- **Critical / Danger (`#EF4444`):** Crimson isolates system faults, compliance breaches, and irreversible actions.
- **Surface & Backgrounds:**
  - Base canvas: `#F8FAFC` (Slate 50).
  - Secondary containers & table headers: `#F1F5F9` (Slate 100).
  - Component cards & modal sheets: Pure White (`#FFFFFF`).
  - Subtle separators & outlines: `#E2E8F0` (Slate 200).

## Typography

Typography prioritizes rapid horizontal scanning, zero ambiguity between numerical characters, and strict baseline alignment. `Inter` serves as the sole typeface across headlines, running copy, and data visualizations.

- **Tabular Figures:** Always apply `font-variant-numeric: tabular-nums` to numerical data, monetary amounts, and timestamps to ensure monospaced vertical column alignment in high-density tables.
- **Hierarchy:** Primary page titles and section metrics leverage semi-bold and bold weights with negative tracking (`-0.02em`). Form labels, table header titles, and metadata leverage uppercase or tracking-adjusted `label-md` / `label-sm` weights.
- **Reading Comfort:** Standard enterprise body size is established at `14px` (`body-md`) with a strict `20px` line-height for balanced vertical cadence in multi-column dashboards.

## Layout & Spacing

The layout is architected around a desktop-first, highly responsive fixed-fluid hybrid grid optimized for ultrawide and dual-monitor workstation environments, scaling downward gracefully to tablets and laptops.

### Grid & Layout Structure
- **Desktop (1280px and above):** 12-column dynamic fluid grid flanked by a collapsible 260px left primary rail navigation and a persistent 64px global quick-access utility utility panel. Standard gutters are fixed at `1.5rem` (`24px`).
- **Data Workspaces:** Unconstrained dashboards with fixed canvas margin of `2rem` (`32px`) to maximize table width across 1440p and 4K setups.
- **Tablet (768px - 1279px):** 8-column layout. Navigation rail collapses to an icon drawer (68px). Gutters shift to `1rem` (`16px`).
- **Mobile (< 768px):** 4-column layout with sheet overlays for contextual panels.

### Internal Spacing Cadence
All interior component clearances adhere strictly to a 4px baseline sub-grid (`0.25rem` multipliers). Compact horizontal grouping (`space-xs` and `space-sm`) preserves actionable density across table actions and data filter toolbars.

## Elevation & Depth

This design system avoids heavy drop shadows, opting instead for structural **Tonal Layering** paired with fine **Ghost Outlines** (`#E2E8F0`) to preserve extreme precision.

### Layer Tiers
- **Canvas Base (Level 0):** Pure Slate 50 (`#F8FAFC`). Flat substrate for high-density tables and layout wrappers.
- **Card & Data Panels (Level 1):** Solid `#FFFFFF` enclosed by a 1px border (`#E2E8F0`). Subtle ambient drop shadow: `0px 1px 3px rgba(15, 23, 42, 0.04), 0px 1px 2px rgba(15, 23, 42, 0.02)`.
- **Dropdowns, Filter Flyouts & Popovers (Level 2):** Layered `#FFFFFF` with `0px 4px 6px -1px rgba(15, 23, 42, 0.08), 0px 2px 4px -2px rgba(15, 23, 42, 0.04)` and border `#CBD5E1`.
- **Modals, Slide-over Drawers (Level 3):** Crisp elevation against a 40% opacity Slate-900 back-drop (`rgba(15, 23, 42, 0.4)`): `0px 20px 25px -5px rgba(15, 23, 42, 0.1), 0px 8px 10px -6px rgba(15, 23, 42, 0.04)`.

## Shapes

The design system enforces a restrained **Soft (`1`)** shape language. Tight edge radii reinforce structural stability, maximizing cell space in tabular interfaces.

- **Standard Elements (0.25rem / 4px):** Form inputs, buttons, table cell selections, dropdown items, and individual permission toggle switches.
- **Containers & Cards (`rounded-lg` / 0.5rem / 8px):** Dashboard panels, modal dialogues, analytical charts, and slide-in trays.
- **Micro Badges (`rounded-full` / 9999px):** Applied selectively to status chips and notification count counters to create distinct typographic contrast from rigid rectangular data blocks.

## Components

### 1. Data Tables
- **Header:** Background `#F1F5F9`, typography `label-sm` in `#64748B`, uppercase, sorted indicators with dual-state arrow icons. Border bottom 1px `#CBD5E1`.
- **Rows:** Minimum height 44px. Alternating row colors are disabled; clean `#FFFFFF` is used throughout. 
- **Hover State:** Row background transitions to `#F8FAFC` with an active 2px left border accent in `#2563EB`.
- **Numeric Cells:** Right-aligned, `font-variant-numeric: tabular-nums`.

### 2. Status Badges & Chips
- Soft tint fills with high-contrast text:
  - **Success (Approved, Reconciled):** Background `#ECFDF5`, text `#065F46`, border `#A7F3D0`.
  - **Warning (Pending, Review):** Background `#FFFBEB`, text `#92400E`, border `#FDE68A`.
  - **Critical (Failed, Suspended):** Background `#FEF2F2`, text `#991B1B`, border `#FECACA`.
  - **Neutral / Draft:** Background `#F1F5F9`, text `#475569`, border `#E2E8F0`.
- Padding: `2px 8px`, font size: `11px`, weight `600`.

### 3. Action Buttons
- **Primary:** Solid `#0F172A` background, text `#FFFFFF`, hover `#1E293B`. Trailing/leading iconography standard size `16px`.
- **Accent:** Background `#2563EB`, text `#FFFFFF`, hover `#1D4ED8`. Focus outline: 2px offset with `#3B82F6`.
- **Secondary / Outline:** Background `#FFFFFF`, border 1px `#E2E8F0`, text `#1E293B`, hover `#F8FAFC`.
- **Destructive:** Soft background `#FEF2F2`, border 1px `#FCA5A5`, text `#DC2626`, hover `#FEE2E2`.

### 4. Input Fields & Selects
- Height 36px (compact enterprise density).
- Background `#FFFFFF`, 1px border `#CBD5E1`. Focus state: border `#2563EB`, subtle ring `0 0 0 1px #2563EB`.
- Helper text in `#64748B`, error text in `#EF4444`.

### 5. Access Permission Matrix (Toggle Switches)
- Binary switches: 36px width × 20px height. Inactive handle `#94A3B8` over track `#E2E8F0`.
- Active state track `#2563EB` with pure white thumb shifted 16px.
- Hovering permission cells reveals inherited enterprise role tooltips without shifting table alignment.

### 6. Modal Dialogs & Sheets
- Clean 8px radius, header separated by 1px `#E2E8F0` border.
- Action footer locked at the base with primary actions pinned to the right. 
- Backdrop: `rgba(15, 23, 42, 0.4)` with 4px backdrop-filter blur.