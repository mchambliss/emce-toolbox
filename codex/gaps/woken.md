**While any stream is busy,** keep waiting with `wait_threads` on the busy
  streams' chats only, each with its last cursor: nothing else wakes you. A wait
  that brings no new turn changes nothing: wait again. For each new turn, known
  by its thread and turn ids, read what that chat said with `read_thread`, act on
  it once, and
