**While a stream is busy,** keep one `schedule` timer, with `DurationSeconds` 1800
  and `TimerCondition` `"any"`. A message cancels it, so set it again after each
  one. A stream that `manage_subagents` lists as `waiting_for_dependents` waits for
  its own agents or tasks, however old its `lastStepTime`: it hasn't stopped. When
  the timer fires,
