# Merge conflict: README.md

## How it happened
- Branch `feature/setup-script` changed the "Monitoring:" line of README.md to describe setup.sh.
- Meanwhile `main` changed the same line to describe configurable thresholds.
- Merging `main` into the branch failed: Git could not tell which version of the line to keep.

## How it was resolved
1. `git merge main` -> "CONFLICT (content): Merge conflict in README.md".
2. Opened README.md and found the markers:
   - `<<<<<<< HEAD` ... `=======`: my branch's version
   - `=======` ... `>>>>>>> main`: the version from main
3. Both lines were correct and complementary, so both were kept and the markers removed.
4. `git add README.md` then `git commit` completed the merge, and `git push` updated the branch.

## Lesson
Merge `main` into a long-lived branch regularly, and keep pull requests small, so conflicts stay small.
