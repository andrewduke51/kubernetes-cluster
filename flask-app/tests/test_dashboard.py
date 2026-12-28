from datetime import date
import unittest
from unittest.mock import patch
import dashboard

class DashboardTests(unittest.TestCase):
    def test_aggregate_allowlists(self):
        data = [{"time_stamp":"12/28/26 - 12:00:00", "ip_addresses":"203.0.113.5, 10.0.0.5", "request_data":{"path":"/admin", "method":"POST", "data":"DO_NOT_RENDER"}}, {"time_stamp":"12/28/26 - 12:01:00", "ip_addresses":"bad-source", "request_data":{"path":"<script>","method":"<script>"}}, {"time_stamp":"12/01/26 - 10:00:00", "ip_addresses":"203.0.113.7"}]
        stats=dashboard.aggregate(data,date(2026,12,28))
        self.assertEqual(stats["week"],2)
        self.assertEqual(stats["unique"],1)
        self.assertEqual(dict(stats["endpoints"]),{"/admin":1,"Other":1})
        self.assertNotIn("DO_NOT_RENDER",str(stats))
        self.assertNotIn("<script>",str(stats))
        self.assertNotIn("request_data.data",dashboard.FIELDS)
    @patch("dashboard.betweenus",return_value=None)
    @patch("dashboard.nelson",return_value=None)
    def test_private_routes_and_unavailable_state(self,*_):
        client=dashboard.app.test_client()
        self.assertEqual(client.get("/healthz").status_code,204)
        self.assertEqual(client.get("/admin").status_code,404)
        r=client.get("/dashboard")
        self.assertEqual(r.status_code,200)
        self.assertIn(b"temporarily unavailable",r.data)
        self.assertEqual(r.headers["Cache-Control"],"no-store")
