## Summary

- <What changed>
- <What changed>

## Motivation

<Why this change is needed>

## Test Plan

- [ ] Checker tests pass: `cd scripts/checks && python3 -I -m unittest discover -p 'test_*.py'`
- [ ] A change under the app packages or `app/scripts` follows `sk-cli--skilled-transcriber/references/code-conventions.md`, `python3 -I scripts/checks/convention_check.py app` reports `violations=0`, and the pull request says which behavior it changes and why
- [ ] The test gate and `bash scripts/app.sh build` pass on macOS when the app changed
- [ ] A UI change re-renders the screenshot library, rebuilds its index and `python3 -I scripts/checks/check_readme_images.py --root .` passes for the README screenshots
- [ ] No meeting content, colleague name or email address in a tracked file

## Additional Context

<Anything else a reviewer needs>
