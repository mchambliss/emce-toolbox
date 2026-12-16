## A parallel plan

A spec in waves, written for parallel streams from the start, when the owner asks
for one. It holds everything streams share. A `## Parallel streams` section in its
main file takes the place of full outlines.

Beside the design, it holds:

- the shape of what streams share: each shared unit, interface, data format and
  rule, with its home and the streams that use it;
- the exact values and limits that more than one stream must respect;
- the checks that span streams, and what "finished" means for each wave;
- under `## Parallel streams`, each finished wave as a summary, the path of the
  part that holds the current wave's full cut, and each later wave sketched,
  roughly what it builds, until it is cut.

**A full cut:**

- names each stream, the requirements it builds, the files it owns, the shared
  files it adds to and how, the interfaces it provides and uses, and what it
  waits for;
- puts every change to a shared seam, such as an interface, a shared unit, a
  generated file or a file several streams need, in a stream that merges before
  the streams that use it: a seam stream. Its outline, a seam outline, is
  written with the cut, and the cut points at it;
- groups the rest by the code it changes, a whole feature to a stream where it
  can be, so that streams own disjoint files;
- keeps each stream at most Medium;
- when the project has no quick way to run one test, or no CI that runs the
  same commands, names the stream that sets it up, which merges first;
- puts every requirement in exactly one stream.

Approving the plan approves every wave's cut, each with its seam outlines. A later
cut that goes beyond the spec, has a `critical` open after its review, or is one
the owner asked to see first waits until they approve it. A seam outline's status
line changes once its cut is approved.

**At a pause,** once every stream has merged, the wave has landed, and the spec
drops what only landed waves used, by the spec contract. The wave's summary takes
the place of its cut. It names the commit on the default branch that the wave
ended at, each stream with the requirements it built, and the wave's checkpoint,
`docs/build/checkpoints/<wave>.md`.

## A stream's outline

`docs/build/outlines/wave-<n>-<stream>.md`: a wave's outline, by the spec
contract, for the stream's scope only. It starts with these lines, where paths
are from the top of the working tree:

```text
# Outline: <stream>, wave <n>
Spec: <the main file's path>
Relies on:
- <path>
- <path>
Status: draft
Where this outline and the spec differ on anything streams share, the spec governs.
```

Once approved, the status reads `Status: approved <date>`.

The outline:

- is at most Medium;
- changes only the files the stream owns, and adds to shared files as the cut
  says. Its tasks say what they add to each shared file, since its builders
  don't read the cut;
- uses the shared units, interfaces and values in the spec, and plans no shared
  unit the spec doesn't hold. A seam outline builds the shared units the cut
  gives it;
- plans no unit that another stream's approved outline already plans, since
  such a unit is shared;
- covers every requirement in its scope.
