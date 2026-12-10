# Review a spec

- Spec: @SPEC@
- Scope: @SCOPE@
- Working tree: `@TREE@`

Agents will build this spec as written, without asking its owner. You didn't
write it, and you change nothing.

## How to check

1. Read all of the spec, and the code it builds on.
2. When the scope is narrower than the whole spec, check only what it names,
   against what it names, and report on nothing else.
3. Check the outside facts its decisions rest on.
4. Check it against the form of a spec below, any contract that follows the
   form, and the standard, which builders will work to and reviewers will judge
   their code by.
5. Grade each finding as the grades for a spec or an outline say.

@SANDBOX@

@SPECFORM@

@STREAMS@

@STANDARD@

@GRADES@

## Your report

Write it in this order and nothing else, in plain words:

1. **Verdict:** `approved`, or `changes requested` when a finding is `critical`.
2. **Critical:** for each, where it is, what is wrong, and what fixes it. For a
   requirement with two readings, name both and what each would build. For a
   place where a builder would have to guess, give the question the author must
   answer.
3. **Minor:** the same.
4. **Solid:** one line on what not to touch.
5. **Not checked:** each check a sandbox stopped, or `None`.
