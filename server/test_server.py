import unittest
import server

class DbTest(unittest.TestCase):
    def test_seed_and_new_price(self):
        con = server.connect(":memory:")
        self.assertTrue(server.types(con))
        first = server.offers(con, "gasolina_comum")[0]
        server.add_price(con, first["market"]["id"], "gasolina_comum", 1.23)
        after = server.offers(con, "gasolina_comum")
        self.assertEqual(after[0]["price"], "1.23")
        self.assertEqual(len({o["market"]["id"] for o in after}), len(after))
        with self.assertRaises(ValueError):
            server.add_price(con, 1, "gasolina_comum", 5)

if __name__ == "__main__":
    unittest.main()
