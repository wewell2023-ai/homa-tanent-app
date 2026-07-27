# Design System V2 Consolidation Plan

## Purpose

This plan consolidates the Flutter app into a single, Cupertino-first design system that preserves the current product identity while making it more premium, consistent, and scalable.

It is based on the design system audit findings:

- The app currently has a modern shared token set in `lib/design_system/tokens/*`
- A legacy duplicate token bundle still exists in `lib/design_system/design_tokens.dart`
- `lib/core/theme.dart` is a thin Cupertino entrypoint, but it does not fully govern the UI
- Most screens still rely on inline styling and local component variants

This document is a migration plan only. No Dart files are changed in this phase.

---

## Design System Principles

1. **Cupertino-first**
   - Preserve the app’s iOS-native feel.
   - Keep Material usage incidental and wrapped by shared primitives when needed.

2. **Single source of truth**
   - One canonical token set for color, spacing, radius, typography, shadows, status colors, motion, and icon usage guidance.

3. **Semantic over literal**
   - Screen code should use roles such as `surface`, `textSecondary`, `statusSuccess`, not raw hex values.

4. **Composable primitives**
   - Shared widgets should encapsulate appearance and behavior rather than re-implementing styling in feature screens.

5. **Premium but restrained**
   - Use cleaner hierarchy, softer surfaces, and more consistent rhythm.
   - Avoid decorative excess and avoid introducing a second visual language.

---

## Source of Truth Decision

### Keep

- `lib/design_system/design_system.dart`
- `lib/design_system/tokens/*`
- `lib/widgets/*` shared primitives

### Deprecate

- `lib/design_system/design_tokens.dart`
- `lib/core/theme.dart` as a design-token source if it continues duplicating color/text definitions
- any feature-local “theme-like” entrypoints or repeated token bundles

### Recommended ownership model

- `lib/design_system/tokens/*` becomes the authoritative token layer
- `lib/widgets/*` becomes the canonical primitive component layer
- feature screens should consume these layers and avoid inline styling except for tightly scoped one-offs

---

## Proposed Design System V2 Structure

```text
lib/
  design_system/
    design_system.dart
    tokens/
      colors.dart
      typography.dart
      spacing.dart
      radius.dart
      shadows.dart
      surfaces.dart
      status_colors.dart
      motion.dart
      icons.dart
    components/
      app_text.dart
      app_button.dart
      app_card.dart
      app_surface.dart
      app_chip.dart
      app_status_badge.dart
      app_section_header.dart
      app_list_tile.dart
      app_avatar.dart
      app_bottom_nav.dart
      app_fab.dart
      app_input.dart
      app_empty_state.dart
      app_timeline.dart
      app_reservation_card.dart
      app_announcement_card.dart
      app_quick_action_tile.dart
  widgets/
    ...existing shared primitives, migrated to use design_system/components or re-exported
```

### Notes

- The `components/` folder is the long-term home for shared visual primitives.
- `lib/widgets/*` can remain as compatibility wrappers during migration, then be reduced or re-exported.
- `design_system/design_system.dart` should become the public barrel export for tokens and primitives.

---

## Token Scale V2

### 1) Color Roles

Keep a semantic palette rather than a purely brand-palette-first approach.

#### Core roles

- `primary`
- `primaryForeground`
- `accent`
- `accentForeground`
- `background`
- `surface`
- `surfaceElevated`
- `surfaceMuted`
- `border`
- `borderStrong`
- `textPrimary`
- `textSecondary`
- `textTertiary`
- `textDisabled`

#### Status roles

- `success`
- `warning`
- `error`
- `info`
- `pending`
- `urgent`

#### Contextual roles

- `overlayScrim`
- `selected`
- `highlighted`
- `critical`
- `glassTint`
- `glassBorder`

#### Color policy

- Prefer semantic tokens in screens and components.
- Hardcoded color literals should be limited to:
  - illustrations
  - gradients with a strong design intent
  - one-off branded art assets
- Colors already repeated throughout the app should be collapsed into token aliases.

### 2) Typography Scale

The app should keep a small, expressive scale.

#### Proposed semantic styles

- `display`
- `headline`
- `title`
- `body`
- `bodyEmphasis`
- `bodySm`
- `caption`
- `label`
- `micro`

#### Recommended scale

- `display`: 28-32, semibold/bold
- `headline`: 22-24, semibold
- `title`: 17-18, semibold
- `body`: 15-16, regular
- `bodySm`: 13-14, regular
- `caption`: 11-12, medium
- `label`: 13-14, semibold
- `micro`: 10-11, medium

#### Font policy

- Use one primary Latin family consistently.
- Keep the existing Arabic/Persian fallback path if supported by product requirements.
- Avoid introducing additional families unless there is a clear localization reason.

### 3) Spacing Scale

The audit showed the app already uses many spacing values beyond the current token set.

#### Proposed canonical scale

- `2`
- `4`
- `6`
- `8`
- `10`
- `12`
- `16`
- `20`
- `24`
- `32`
- `40`
- `48`

#### Guidance

- Use `4/8/12/16/24/32` as the default rhythm.
- Reserve `10/20/40/48` for specific layout needs.
- Avoid arbitrary spacing values outside the scale unless there is a design justification.

### 4) Radius Scale

The app is pill-heavy, which is fine, but the scale should be explicit.

#### Proposed canonical scale

- `sm`: 8
- `md`: 12
- `lg`: 16
- `xl`: 20
- `pill`: 999

#### Guidance

- `8-16` for cards, inputs, surfaces
- `999` for chips, pills, nav elements, badges
- Avoid random radii like `18`, `22`, `26`, `30` unless they become documented component variants

### 5) Shadow / Elevation Scale

The audit shows the app already prefers subtle shadows and glass blur rather than strong elevation.

#### Proposed canonical scale

- `none`
- `sm`
- `md`
- `lg`
- `glass`

#### Guidance

- Default to `none` for most cards.
- Use `sm` for lightweight depth.
- Use `glass` for tab bars, floating controls, and premium overlays.
- Avoid local shadow values unless they correspond to one of the approved scales.

### 6) Status Badge Variants

Define a stable set of badge tones and behavior.

#### Variants

- `success`
- `warning`
- `error`
- `info`
- `pending`
- `urgent`
- `neutral`

#### Rules

- Status badges should always use semantic color roles.
- Human-readable labels should be generated by shared formatting helpers.
- Badge shape, padding, and text weight should be consistent across the app.

### 7) Card Variants

Cards should be standardized by intent, not by screen.

#### Variants

- `surface`
- `surfaceElevated`
- `outlined`
- `glass`
- `critical`
- `interactive`

#### Rules

- Cards should use tokenized spacing, radius, border, and shadow.
- The card variant should drive border/shadow behavior.
- Feature-specific card styles should be layered on top of a shared base, not recreated from scratch.

### 8) Button Variants

#### Variants

- `primary`
- `secondary`
- `accent`
- `danger`
- `ghost`
- `link`
- `icon`

#### Rules

- Button height and padding should be standardized.
- Large CTA, compact icon button, and inline action button should be distinct variants.
- Disabled state should be handled centrally.

### 9) Motion / Durations

Create a small motion token set.

#### Proposed durations

- `instant`: 0ms
- `fast`: 120ms
- `medium`: 180ms
- `standard`: 220ms
- `slow`: 300ms
- `modal`: 360ms

#### Proposed curves

- `easeOut`
- `easeInOut`
- `easeOutCubic`
- `cupertino`

#### Motion rules

- Use subtle motion only.
- Prefer scale/fade/slide over bouncing or elastic motion.
- Reserve longer timings for sheets, bottom nav transitions, and premium hero effects.

### 10) Icons

#### Token strategy

- Keep `CupertinoIcons` as the primary system icon source.
- Add an icon guidance file for:
  - primary UI icons
  - action icons
  - status icons
  - hero/feature icons

#### Rules

- Use SVG assets only where a branded icon is required.
- Avoid mixing icon families within the same component unless intentional.
- Normalize sizes for tab bars, list rows, chips, and badges.

---

## Component Standards

These are the reusable standards the app should converge on.

### 1) AppText

Purpose:
- Shared semantic text primitive that maps to tokenized typography.

Standard behavior:
- Accepts semantic variants rather than forcing inline `TextStyle`.
- Supports color override and maximum lines.
- Defaults to token typography and semantic color roles.

### 2) AppButton

Purpose:
- Unified button primitive for all screens.

Standard behavior:
- Variants: primary, secondary, accent, danger, ghost, link, icon.
- Standard height, icon placement, loading state, and disabled state.
- No local button sizing unless a variant requires it.

### 3) AppCard

Purpose:
- Base card primitive for surfaces and containers.

Standard behavior:
- Radius and border governed by token scale.
- Shadow is variant-based.
- Supports optional header, body, footer slotting in higher-level wrappers.

### 4) AppSurface

Purpose:
- A general-purpose surface shell for sheets, hero blocks, and premium container treatment.

Standard behavior:
- Supports background, blur, border, and elevation variants.
- Used when a component is not strictly a card but still needs a deliberate surface.

### 5) AppChip

Purpose:
- Small interactive pill or status filter.

Standard behavior:
- Variants: filled, outlined, glass, status.
- Single-line text, icon optional.
- Pill radius, fixed vertical rhythm, compact padding.

### 6) AppStatusBadge

Purpose:
- Standard badge for states, approvals, or workflow markers.

Standard behavior:
- Built from `StatusColors`.
- Supports label override, tone override, icon optional.
- Keeps padding, radius, and text size consistent.

### 7) AppSectionHeader

Purpose:
- Standard screen section header with title and optional action.

Standard behavior:
- Title, subtitle, and trailing action slots.
- Common spacing and hierarchy.

### 8) AppListTile

Purpose:
- Standard row item for menus, settings, lists, and action rows.

Standard behavior:
- Leading icon/avatar, title, subtitle, trailing indicator.
- Uses tokenized vertical rhythm.

### 9) AppAvatar

Purpose:
- Profile / initials / building / entity avatar primitive.

Standard behavior:
- Variants: image, initials, icon, fallback.
- Sizes are tokenized.

### 10) AppBottomNav

Purpose:
- Stable bottom navigation pattern.

Standard behavior:
- Uses consistent height, badge support, active state, and glass treatment where appropriate.

### 11) AppFloatingActionButton

Purpose:
- Primary floating action and assistant entry patterns.

Standard behavior:
- Circular or pill variants.
- Shared icon sizing and shadow treatment.

### 12) AppInput

Purpose:
- Text field, search field, and composer foundation.

Standard behavior:
- Standard label, placeholder, helper, error, prefix, and suffix slots.
- Consistent border/radius/focus state.

### 13) AppEmptyState

Purpose:
- Shared empty state shell.

Standard behavior:
- Icon, title, message, optional action.
- Layout and spacing aligned across screens.

### 14) AppTimeline

Purpose:
- Standard activity/timeline pattern.

Standard behavior:
- Dot, vertical rhythm, date grouping, message body, metadata line.

### 15) AppReservationCard

Purpose:
- Shared booking/reservation entity card.

Standard behavior:
- Status badge, date/time, location, CTA area.

### 16) AppAnnouncementCard

Purpose:
- Standard announcement/notice card.

Standard behavior:
- Priority/status chips, title, summary, timestamp, action slot.

### 17) AppQuickActionTile

Purpose:
- Standard compact action entry.

Standard behavior:
- Icon, label, optional subtitle.
- Supports disabled and emphasized states.

---

## Files to Keep, Deprecate, or Migrate

### Keep as core sources of truth

- `lib/design_system/design_system.dart`
- `lib/design_system/tokens/*`
- `lib/widgets/*` shared primitives

### Deprecate

- `lib/design_system/design_tokens.dart`
  - Replace with the canonical token set.
  - Keep only until all references are migrated.

- `lib/core/theme.dart`
  - Keep only as a minimal Cupertino entrypoint if needed.
  - Remove duplicated token definitions and make it a consumer of the canonical tokens.

- any feature-local styling “entrypoints”
  - examples: local palette files, duplicated shadow constants, screen-specific text scales

### Migrate gradually

- `lib/widgets/liquid_glass_tab_bar.dart`
- `lib/widgets/app_button.dart`
- `lib/widgets/app_card.dart`
- `lib/widgets/app_text_field.dart`
- `lib/widgets/status_chip.dart`
- `lib/widgets/empty_state.dart`
- `lib/widgets/operational_card.dart`
- `lib/widgets/operational_timeline.dart`

---

## Migration Strategy

### Phase 1: Token Cleanup

Goal:
- Establish a single semantic source of truth and remove token duplication.

Files to touch:
- `lib/design_system/tokens/colors.dart`
- `lib/design_system/tokens/typography.dart`
- `lib/design_system/tokens/spacing.dart`
- `lib/design_system/tokens/radius.dart`
- `lib/design_system/tokens/shadows.dart`
- `lib/design_system/tokens/surfaces.dart`
- `lib/design_system/tokens/status_colors.dart`
- `lib/design_system/design_system.dart`
- `lib/design_system/design_tokens.dart` (deprecated, not deleted yet)
- `lib/core/theme.dart`

Risk level:
- Medium

Expected visual impact:
- Low immediate impact, high consistency gain.
- Fewer mismatched colors/typography values.

Testing checklist:
- App launches and renders all shells
- No theme regressions in home, onboarding, and splash
- Status badges still render correctly
- No compile errors from token renames

Rollback strategy:
- Repoint imports back to legacy token files if a migration breaks.
- Keep `design_tokens.dart` until the migration is proven stable.

---

### Phase 2: Shared Components

Goal:
- Turn the shared widgets into deliberate primitives with stable variants.

Files to touch:
- `lib/widgets/app_button.dart`
- `lib/widgets/app_card.dart`
- `lib/widgets/app_text_field.dart`
- `lib/widgets/status_chip.dart`
- `lib/widgets/empty_state.dart`
- `lib/widgets/operational_card.dart`
- `lib/widgets/operational_timeline.dart`
- `lib/widgets/app_page_scaffold.dart`
- `lib/widgets/operational_bottom_sheet.dart`
- `lib/widgets/notification_badge_icon.dart`
- `lib/widgets/loading_indicator.dart`
- `lib/widgets/skeleton_loader.dart`

Risk level:
- Medium

Expected visual impact:
- Moderate.
- The app begins to feel more coherent and less screen-by-screen custom.

Testing checklist:
- Buttons, cards, fields, badges, and sheets look consistent
- Empty states do not regress
- Skeletons still align with cards and lists
- Timelines still render correctly

Rollback strategy:
- Maintain backward-compatible constructors and defaults.
- Add wrapper variants instead of removing old parameters immediately.

---

### Phase 3: Home Screen Migration

Goal:
- Make the home experience the first consumer of the consolidated system.

Files to touch:
- `lib/features/home/screens/resident_home_screen.dart`
- `lib/features/home/widgets/home_dashboard_header.dart`
- `lib/features/home/widgets/home_weather_hero_section.dart`
- `lib/features/home/widgets/home_dashboard_content.dart`
- `lib/features/home/widgets/home_dashboard_announcements.dart`
- `lib/features/home/widgets/home_quick_actions.dart`
- `lib/features/home/widgets/home_metric_strip.dart`
- `lib/features/home/widgets/home_section_header.dart`
- `lib/features/home/widgets/home_blur_scroll_panel.dart`
- `lib/features/home/widgets/glass_surface.dart`
- `lib/features/theme_engine/presentation/widgets/building_hero_widget.dart`

Risk level:
- High

Expected visual impact:
- High.
- This is the most visible screen and will define whether the V2 system feels premium.

Testing checklist:
- Home loads correctly in all building states
- Weather hero, dashboard header, and quick actions remain functional
- Safe areas and scrolling do not break
- No text overflow on smaller devices

Rollback strategy:
- Keep the old visual paths behind shared wrappers until the new layout is stable.
- Migrate section by section rather than all at once.

---

### Phase 4: Reservation / Parking / Guest Suite Cards

Goal:
- Standardize the app’s most repeated operational card patterns.

Files to touch:
- `lib/features/amenities/screens/amenities_list_screen.dart`
- `lib/features/amenities/screens/amenity_detail_screen.dart`
- `lib/features/amenities/screens/create_reservation_screen.dart`
- `lib/features/amenities/screens/my_reservations_screen.dart`
- `lib/features/amenities/widgets/reservation_calendar.dart`
- `lib/features/guest_suites/screens/guest_suite_screen.dart`
- `lib/features/guest_suites/screens/guest_suite_detail_screen.dart`
- `lib/features/guest_suites/screens/guest_suite_reservation_screen.dart`
- `lib/features/guest_suites/widgets/guest_suite_cards.dart`
- `lib/features/guest_suites/widgets/guest_suite_status.dart`
- `lib/features/visitor_parking/screens/visitor_parking_list_screen.dart`
- `lib/features/visitor_parking/widgets/visitor_parking_calendar.dart`
- `lib/features/visitor_parking/widgets/visitor_parking_home_card.dart`

Risk level:
- High

Expected visual impact:
- High.
- Reservation flows will become more consistent, premium, and easier to scan.

Testing checklist:
- Booking, cancellation, and detail views still work
- Status badges and action rows remain accurate
- Calendar/date controls still behave properly
- Mobile layouts do not overflow

Rollback strategy:
- Keep existing card variants available until each screen is migrated.
- Use adapter wrappers if necessary to avoid changing business logic.

---

### Phase 5: Remaining Screens

Goal:
- Bring the remaining surfaces into the same system without causing churn.

Files to touch:
- `lib/features/maintenance/*`
- `lib/features/lost_found/*`
- `lib/features/moves/*`
- `lib/features/notifications/*`
- `lib/features/onboarding/*`
- `lib/features/profile/*`
- `lib/features/services/*`
- `lib/features/staff/*`
- `lib/features/units/*`
- `lib/features/verification/*`
- `lib/features/verifications/*`
- `lib/features/work_orders/*`
- `lib/features/conversations/*`
- `lib/features/resident_assistant/*`

Risk level:
- Medium to high depending on the screen

Expected visual impact:
- Broad consistency improvement across the app.

Testing checklist:
- Each migrated screen still renders key workflows
- Existing action sheets, sheets, and cards remain usable
- Typography and spacing are visually consistent
- No regressions in accessibility or overflow

Rollback strategy:
- Migrate screen families one at a time.
- Avoid “big bang” replacement.

---

### Phase 6: Remove Deprecated Tokens

Goal:
- Remove the legacy design entrypoints after all consumers are migrated.

Files to touch:
- `lib/design_system/design_tokens.dart`
- `lib/core/theme.dart` if it still duplicates token values
- any remaining imports that reference the deprecated files

Risk level:
- Medium

Expected visual impact:
- None if migration is complete.
- Major maintainability improvement.

Testing checklist:
- Full app builds without legacy imports
- No unresolved references to deprecated token names
- Design primitives still compile and render

Rollback strategy:
- Keep the deprecated files in git history until after a full regression pass.
- If needed, temporarily restore them as pass-through shims.

---

## Governance Rules After V2

1. New screens should use tokens first, not local literals.
2. New reusable UI should be created as shared primitives, not copied into feature folders.
3. Feature code may use inline styling only for narrowly scoped emphasis or illustration effects.
4. If a style appears in 3 or more places, it should be tokenized or promoted to a shared component.
5. Any new shadow, radius, or spacing value must be added to the canonical token scale or documented as a deliberate exception.

---

## Suggested Success Criteria

The V2 consolidation is successful when:

- The app only has one active design token source of truth
- Shared components cover the common UI patterns
- The home screen and major workflows visually align
- Inline styling decreases substantially
- New UI can be built without inventing one-off styling patterns
- Deprecated token files can be removed safely

