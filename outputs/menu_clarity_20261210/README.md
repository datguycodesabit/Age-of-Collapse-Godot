# Menu clarity review — 2026-12-10

- [Opening menu, 1280×720](menu-1280x720.png)
- [Opening menu, 1024×600](menu-1024x600.png)
- [Resume state](resume.png)
- [Boss results](results.png)

All four captures were visually inspected; image-checks.json reports no flags.
validation.txt records the full successful `sh tools/validate.sh` run on Godot
4.7.2. review.txt records zero failures from the temporary windowed review.gd
probe, which checks logical viewport bounds, keyboard focus, difficulty values,
and results controls. The probe creates an in-memory boss-results fixture;
it does not claim a played boss victory or modify user saves. Its capture
destinations are temporary paths under /tmp.

The first sandboxed validator run failed on macOS certificate/settings access;
the successful run used the required host access. No deployment was performed.
