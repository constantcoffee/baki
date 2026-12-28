# Interaction design review

Copy this file into a project brief or ask a coding agent to review a build against it. Apply each rule where the interaction exists. Document deliberate exceptions.

## Before drawing

1. **Name the essential answer.** Finish “Someone opens this to find or do ___.” Hide every secondary feature. Can they still succeed?
2. **Decide how much attention the product deserves.** A glance, a repeated edit and an occasional review need different amounts of ceremony. Try the main action ten times in a row.
3. **Give each state a clear meaning.** Separate live, preview, saved, pending and failed values. A user should know what would survive leaving the screen.

## While building

4. **Keep a stable reference.** Anchor the selected object, current position or original value while someone explores. Compare before and after screenshots for unintended jumps.
5. **Make the content useful to touch.** Let a chart scrub, a swatch preview and a list item expose its own actions. Give small marks larger invisible targets. Provide visible and keyboard alternatives.
6. **Match input to the device.** Translate intent across platforms. A mobile hold might become a hover preview, context menu or keyboard command. Check every touch-only and hover-only path.
7. **Give feedback at the source.** Show the press immediately. Confirm success only after the operation finishes. Keep the user's input intact when it fails and give a nearby way to retry.
8. **Make exploration cheap.** Preview before committing an expensive choice. Define release, Escape, outside click and undo. Test a change of mind halfway through a gesture.
9. **Let the user set the pace.** Follow direct input without easing. Make settling motion interruptible. Remove any flourish that delays a repeated task. Respect Reduce Motion.
10. **Use visual details to encode information.** Give accent color one consistent role. Align changing digits. Pair color with shape or text. Check contrast, zoom and long translations.
11. **Choose one expressive moment.** Tie the brand to a meaningful action or artifact. If the embellishment disappears, the task should still work.
12. **Budget idle work.** Recompute only when visible output changes. Stop hidden animation, release unnecessary resources and resync after wake. Measure before and after.

## Before shipping

Run one normal, one interrupted and one failed task. Repeat with a keyboard, reduced motion and a narrow viewport. Try real content, empty data and the largest plausible value. Report findings in this form.

| Task | What happened | User consequence | Smallest useful change | Verification |
| --- | --- | --- | --- | --- |
| Example · change an appearance setting | Preview saves on hover | Accidental preference changes | Save on selection and cancel on Escape | Reopen after cancel and compare |

Prioritize wrong outcomes, inaccessible controls and data loss first. Then remove friction from frequent actions. Refine decoration last.
