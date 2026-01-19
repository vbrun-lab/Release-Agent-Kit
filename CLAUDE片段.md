## Skill: Release Manager (Project Standard)

### Trigger phrases
- "Release version X.Y.Z"
- "Publish X.Y.Z"
- "Rollback version X.Y.Z"
- "Rollback-clean version X.Y.Z"

### Files involved
- `.release.env` (release config)
- `scripts/package.sh` (atomic packaging)
- `scripts/project_release.sh` (orchestrator)

### Protocol (Release)
1. Ensure a release notes file exists: `RELEASE_NOTES_vX.Y.Z.md` (recommended).
2. Run:
   - `scripts/project_release.sh full X.Y.Z`
3. If it fails:
   - Read the error output carefully.
   - If packaging error: check `.release.env` (`PACKAGE_INCLUDE_PATHS`, paths exist).
   - If git error: check remote, branch, or uncommitted changes.
   - If gh error: run `gh auth status` and ensure repo has releases enabled.

### Protocol (Rollback - safe)
- Run:
  - `scripts/project_release.sh rollback X.Y.Z`
- This creates a new branch `rollback-to-vX.Y.Z` from the tag.
- Verify and merge into `main` if needed.

### Protocol (Rollback-clean - dangerous)
- WARNING: This deletes the GitHub Release and remote tag.
- Run:
  - `scripts/project_release.sh rollback-clean X.Y.Z`
- Type `YES` when prompted.
