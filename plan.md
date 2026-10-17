# Fearless Falcons Cricket Club App — Build Plan

## Product direction

Create a polished, mobile-first Flutter app for **Fearless Falcons Cricket Team** that feels like a premium club product. **Design brief:** use confident editorial typography, a deep midnight/navy foundation, crisp light surfaces, energetic gold accents, disciplined spacing, and purposeful motion. Make the next match the visual focal point; use clear hierarchy, generous touch targets, concise cricket language, and responsive layouts. Every visible control should lead to a useful screen or state, and the visual quality should feel ready for a client presentation. Use refined vector treatments and initials in place of unavailable club/player photography.

This first release is a self-contained, interactive prototype using realistic sample data. A backend, authentication, live scoring, and persistent club data are not assumed because no service or product requirements were provided.

## Phases

1. **Foundation and visual system**
   - Inspect available tooling and establish the smallest maintainable Flutter app structure.
   - Define reusable colors, typography, spacing, cards, and navigation styles for the Fearless Falcons brand.
   - Ensure the app has a polished launch experience and handles phone-sized layouts.

2. **Club home and app navigation**
   - Build a clear home/dashboard with the next fixture, club identity, recent form, and quick links.
   - Add persistent, intuitive navigation between Home, Squad, Fixtures, and Stats.
   - Use clear hierarchy, subtle transitions, and interactive affordances rather than static dashboard decoration.

3. **Interactive club surfaces**
   - Add a searchable, filterable player roster with useful role and profile details.
   - Present upcoming/recent fixtures and make fixture cards reveal relevant match details.
   - Show sample team/player statistics in a legible, visually engaging format.
   - Keep sample content consistent across screens and make selection states obvious.

4. **Polish and verification**
   - Refine responsive behavior, empty/search states, accessibility labels, and touch targets.
   - Run Flutter formatting, static analysis, and available tests; address issues introduced by the implementation.
   - Document the run command and any tooling or platform limitations discovered.

## Acceptance criteria

- The project opens as a usable Flutter app and identifies the club as **Fearless Falcons**.
- The main navigation and primary prototype interactions work without a backend.
- The visual design is cohesive, modern, responsive, and suitable for a client demo.
- The Flutter analyzer and available tests pass, or any environment blocker is reported clearly.

## Delivery status

- **Phase 1 — Foundation and visual system:** Complete. Flutter package metadata, app theme, shared UI components, and run instructions are in place.
- **Phase 2 — Club home and app navigation:** Complete. Dashboard, next-match feature, season snapshot, recent form, and persistent four-tab navigation are implemented.
- **Phase 3 — Interactive club surfaces:** Complete. Searchable/filterable squad, player profiles, expandable fixtures, session-only reminder feedback, and batting/bowling leader views use shared sample data.
- **Phase 4 — Polish and verification:** Refined the stats surface with match-derived Autumn League totals, a top-score calculation based on league results, accessible/tappable leader rows, player summaries, and an empty leaderboard state. The home and stats surfaces now share the same season totals. Added coverage for the derived win rate and opening a leaderboard profile. Flutter formatting and editor diagnostics are clean; widget tests cannot be executed here because Flutter is not installed. Install Flutter, generate Android/iOS platform folders as needed, and run the commands in `README.md` to finish verification.
