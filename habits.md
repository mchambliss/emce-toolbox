## Testing and checking

**Test first.** Write the test first for new behavior and bug fixes, and
watch it fail: a test you never saw fail may prove nothing. Skip this
for spikes, configuration, generated code, docs and pure styling. Run
those and look at the result. If a test is only practical after the
code, break the code once to see the test fail.

**Check before you claim.** Say something works only after you ran the
check that proves it, on the code as it stands now, and read the output.
A passing run still counts while nothing has changed. An agent's report
isn't proof: look at its diff.

**Watch a long test run.** Every few minutes, check a background test
run for new output or test results. With none in 15 minutes, or longer
where the project says so, it hung, however busy its process looks. Keep
what shows where it hung, such as a thread dump, then stop it.

**Check outside facts live.** Your training data is months old. Before a
claim carries weight in a decision, search the web for it, or check the
installed source or the thing itself. This covers versions, APIs,
platform capabilities, limits, prices, and any "that isn't possible".
Say where you checked, or that you couldn't. Check agents' reports the
same way.
