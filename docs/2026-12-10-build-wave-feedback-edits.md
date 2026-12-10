# Edits from build-wave feedback

Fold these prose edits into the plugin. Each gives the exact old text and its
replacement. If your session already changed the old text, keep the intent and
merge the wording by hand. No test pins this prose.

## 1. `steps/review.md`: grades

Leads kept copied code and weakened or dropped tests as `should-fix`, so no
later round ran and nontrivial fixes landed unreviewed.

In the findings table, the Grades row, "Group or branch" column:

```diff
-`must-fix`: it blocks a merge, as does every break of the standard. Otherwise `should-fix`
+`must-fix`: it blocks a merge, as does every break of the standard and every check weakened or dropped. Otherwise `should-fix`
```

## 2. `steps/review.md`: when another round runs

A fix for a `should-fix` added a new concurrent helper, and no reviewer saw it.

In the findings table, "Group or branch" column:

```diff
-| Another round | Only after a real `critical`. Two rounds at most | Only after you fix a `must-fix`. Three rounds at most |
-| Who reviews again | Both | Whoever raised a `must-fix` you fixed |
+| Another round | Only after a real `critical`. Two rounds at most | Only after you fix a `must-fix`, or make a fix that adds a unit or new logic. Three rounds at most |
+| Who reviews again | Both | Whoever raised a finding that called for it |
```

## 3. `steps/review.md`: one commit per fix

Leads passed "fix everything in one pass" on as "one commit", so fix commits
bundled unrelated changes.

```diff
-- Then run the tests for the fixes, and commit. Outside a build, run the
-  project's full check.
+- Then run the tests for the fixes, and commit each fix by itself. Outside a
+  build, run the project's full check.
```

## 4. `skills/build/SKILL.md`: the model

A group with a refactor across many modules and concurrent test rewrites went
to the lighter model, and it produced half the wave's `must-fix` defects.

Under Build, "The model":

```diff
   renames, configuration, docs and routine test additions. Pass neither for any
-  other group, such as one with a marked risk, complex logic or debugging, or
-  one that designs or builds an interface or a shared unit. Judge whether a
-  group is routine from its tasks, not from a label in the spec. With neither,
-  the builder runs on Opus at `high`. Never pass a stronger model or effort.
+  other group, such as one with a marked risk, complex logic, concurrency or
+  debugging, a refactor across many modules, or one that designs or builds an
+  interface or a shared unit. Judge whether a group is routine from its tasks,
+  not from a label in the spec. With neither, the builder runs on Opus at
+  `high`. Never pass a stronger model or effort.
```

## 5. `templates/spec-review.md`: whole copies

A spec meant to remove a copied helper, but its shape named a unit for only
part of it, so the rest stayed copied.

Under "The build outline":

```diff
 - It extracts code the work touches that is copied or tangled, where the work
-  warrants it, and adds nothing for a need the work doesn't have.
+  warrants it, with a unit in the shape for the whole of each copy. It adds
+  nothing for a need the work doesn't have.
```

## 6. `templates/branch-review.md`: leftover copies

The leftover copy sat in code the branch never changed, so no reviewer looked
at it.

Under "What to check, in this order":

```diff
-5. **The standard.** Each break of it in code the range adds or changes, and
-   code in the range that repeats code outside it.
+5. **The standard.** Each break of it in code the range adds or changes, code
+   in the range that repeats code outside it, and any part of a copy the spec
+   removes that is still there.
```

## 7. `templates/branch-review.md`: risks

Reviewers without a sandbox listed "the full check hasn't run" as a risk, though
it runs after review. The rule against listing sandbox limits reached only
sandboxed reviewers. Move it under Risks and widen it.

In the sandbox paragraph:

```diff
 run anything outside the sandbox: a refused request ends your review. When a check
-fails in the sandbox, leave it. Don't list what the sandbox can't do as a risk.
+fails in the sandbox, leave it.
```

Under "Your report":

```diff
 4. **Risks:** what isn't a defect in the diff but could go wrong once it is merged
    or running, such as a migration, configuration, callers, load, or a version or
-   API that looks outdated. Give the check that would settle each.
+   API that looks outdated. Give the check that would settle each. Leave out what
+   a sandbox can't do, and the full check, which runs after review.
```
