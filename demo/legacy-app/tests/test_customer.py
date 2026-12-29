import unittest

from controllers.customer import show_customer


class CustomerTest(unittest.TestCase):
    def test_known_customer(self):
        self.assertEqual(show_customer(42), "Customer: Avery")

    def test_missing_customer(self):
        self.assertEqual(show_customer(0), "Customer: Unknown")
