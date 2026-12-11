**While a stream is busy,** keep one `schedule` timer, with `DurationSeconds` 1800
  and `TimerCondition` `"any"`. When it fires,
