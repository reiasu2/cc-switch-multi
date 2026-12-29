import unittest

from merge_multi import merge_adjacent


class MergeMultiTests(unittest.TestCase):
    def test_insertions_at_the_edges_of_deleted_and_replaced_lines(self):
        base = b"obsolete\nkeep\nlocal\n"
        multi = b"keep\nbeijing\n"
        official = b"obsolete\nlogs\nkeep\nexport\nlocal\n"
        expected = b"logs\nkeep\nexport\nbeijing\n"
        self.assertEqual(merge_adjacent(base, multi, official), expected)
        self.assertEqual(merge_adjacent(base, official, multi), expected)

    def test_version_between_two_custom_fields(self):
        self.assertEqual(
            merge_adjacent(b"app\n1\nid\n", b"multi\n1\ncustom\n", b"app\n2\nid\n"),
            b"multi\n2\ncustom\n",
        )

    def test_same_insert_only_once(self):
        self.assertEqual(merge_adjacent(b"a\n", b"a\nb\n", b"a\nb\n"), b"a\nb\n")

    def test_ambiguous_edits_remain_unresolved(self):
        self.assertIsNone(merge_adjacent(b"a\n", b"b\n", b"c\n"))
        self.assertIsNone(merge_adjacent(b"a\n", b"a\nb\n", b"a\nc\n"))
        self.assertIsNone(merge_adjacent(b"a\nb\n", b"", b"a\nc\nb\n"))
        self.assertIsNone(merge_adjacent(b"a\0", b"b", b"a\0"))


if __name__ == "__main__":
    unittest.main()
