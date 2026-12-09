import json
import tempfile
import unittest
from pathlib import Path

from lookout.core.model import Status
from lookout.core.state import SavedOutboxItem, SavedService, SavedState, StateError, StateStore
from tests.support import START


class StateStoreTest(unittest.TestCase):
    def setUp(self):
        self.folder = tempfile.TemporaryDirectory()
        self.path = Path(self.folder.name) / "state.json"
        self.store = StateStore(self.path)

    def tearDown(self):
        self.folder.cleanup()

    def test_missing_file_is_an_empty_state(self):
        self.assertEqual(self.store.load(), SavedState())

    def test_saved_state_loads_back_the_same(self):
        state = SavedState(
            services={"nas": SavedService(Status.DOWN, START, alerted=True)},
            outbox=[SavedOutboxItem("email", "DOWN: nas", "body", True, 2, START)],
        )
        self.store.save(state)
        self.assertEqual(self.store.load(), state)

    def test_unknown_version_is_refused(self):
        self.path.write_text(json.dumps({"version": 99, "services": {}, "outbox": []}))
        with self.assertRaises(StateError):
            self.store.load()

    def test_save_leaves_no_temporary_files(self):
        self.store.save(SavedState())
        self.assertEqual([p.name for p in Path(self.folder.name).iterdir()], ["state.json"])


if __name__ == "__main__":
    unittest.main()
