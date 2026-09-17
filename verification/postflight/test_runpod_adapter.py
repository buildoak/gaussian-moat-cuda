import contextlib
import copy
import io
import json
import os
from pathlib import Path
import tempfile
import unittest
from unittest import mock
import urllib.error

import runpod_adapter as r


def payload(cloud):
    return {"cloud": cloud, "image": "runpod/test@sha256:" + "a" * 64,
            "gpu": {"id": r.GPU, "count": 1, "minRamPerGpu": 64},
            "disk": 20, "mounts": {"persistent": {"size": 40, "path": "/workspace"}},
            "ports": ["22/tcp"], "startSsh": True, "env": {"PUBLIC_KEY": "ssh-ed25519 AAAA fixture"}}


class Fake:
    def __init__(self):
        self.rows = {}
        self.calls = []
        self.create_error = None
        self.fail_status = None
        self.delete_ambiguous = False
        self.now = 1000

    def pod(self, body, ident):
        return {**copy.deepcopy(body), "id": ident, "status": "RUNNING", "actions": ["terminate", "stop"],
                "createdAt": r.stamp(self.now), "cost": .34 if body["cloud"] == "COMMUNITY" else .74,
                "ssh": {"proxy": None, "direct": {"host": "203.0.113.5", "port": 2211, "username": "root"}}}

    def __call__(self, method, path, body=None):
        self.calls.append((method, path, body))
        if self.fail_status:
            raise r.ApiError(self.fail_status)
        if method == "POST" and path == "/pods":
            row = self.pod(body, "pod" + str(len(self.rows) + 1))
            self.rows[row["id"]] = row
            if self.create_error:
                raise self.create_error
            return 201, copy.deepcopy(row)
        if method == "GET" and path.startswith("/pods?"):
            return 200, {"pods": copy.deepcopy(list(self.rows.values())), "pagination": {"hasNextPage": False, "nextCursor": None}}
        ident = path.split("/")[2]
        if ident not in self.rows:
            raise r.ApiError(404)
        if method == "GET":
            return 200, copy.deepcopy(self.rows[ident])
        if method == "POST" and path.endswith("/action"):
            if body != {"action": "terminate"}:
                raise AssertionError("unexpected mutation")
            del self.rows[ident]
            if self.delete_ambiguous:
                raise r.ApiError()
            return 204, None
        raise AssertionError((method, path))


class AdapterTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.path = Path(self.temp.name) / "campaign.json"
        self.api = Fake()
        self.state = r.make_plan(self.path, {c: payload(c) for c in r.CLOUDS},
                                 {"COMMUNITY": .34, "SECURE": .74}, .20)
        self.arm()

    def arm(self, now=1000):
        state = r.load(self.path)
        state["guard"] = {"pid": os.getpid(), "heartbeat": now, "healthy": True,
                          "last_success": now, "errors": []}
        r.save(self.path, state)

    def create(self, cloud="COMMUNITY", now=1000):
        return r.create_once(self.path, cloud, self.api, now=lambda: now)

    def test_plan_is_local_and_shared_budget(self):
        self.assertEqual(self.state["forecast"], 1.28)
        self.assertIsNone(self.state["t0"])
        self.assertEqual(self.api.calls, [])
        with self.assertRaises(r.AdapterError):
            r.make_plan(self.path.with_name("bad.json"), {c: payload(c) for c in r.CLOUDS},
                        {"COMMUNITY": .8, "SECURE": .8}, .2)

    def test_supported_models_require_exact_planned_identity(self):
        for gpu in r.SUPPORTED_GPUS:
            body = payload("COMMUNITY")
            body["name"] = "fixture"
            body["gpu"]["id"] = gpu
            r.validate_payload(body, "COMMUNITY")
            entry = {"payload": body, "id": None, "requested_at": 1000}
            row = self.api.pod(body, "p1")
            r.verify_identity(row, entry)
            row["gpu"]["id"] = "NVIDIA L40" if gpu != "NVIDIA L40" else r.GPU
            with self.assertRaises(r.AdapterError):
                r.verify_identity(row, entry)
        for gpu in ("NVIDIA H100", "RTX 4090", "NVIDIA GeForce RTX 5090"):
            body["gpu"]["id"] = gpu
            with self.assertRaises(r.AdapterError):
                r.validate_payload(body, "COMMUNITY")

    def test_explicit_budget_and_all_in_rate_limits(self):
        state = r.make_plan(self.path.with_name("flex.json"), {c: payload(c) for c in r.CLOUDS},
                            {"COMMUNITY": 2.02, "SECURE": 1.5}, .2, budget=4)
        self.assertEqual(r.load(self.path.with_name("flex.json"))["budget"], 4)
        for budget, rate in ((4.01, 1), (float("nan"), 1), (4, 2.03), (4, float("inf")), (4, -1)):
            with self.assertRaises(r.AdapterError):
                r.make_plan(self.path.with_name("bad.json"), {c: payload(c) for c in r.CLOUDS},
                            {"COMMUNITY": rate, "SECURE": .5}, .2, budget=budget)
        state["budget"] = 3.99
        r.save(self.path.with_name("flex.json"), state)
        with self.assertRaises(r.AdapterError):
            r.load(self.path.with_name("flex.json"))

    def test_legacy_schema_stays_readable_and_restrictive(self):
        state = r.load(self.path)
        state["schema"] = 1
        state.pop("limits_sha256")
        for entry in state["pods"].values():
            entry.pop("planned_payload")
            entry.pop("planned_payload_sha256")
        r.save(self.path, state)
        self.create()
        state = r.load(self.path)
        self.assertEqual(state["schema"], 1)
        state["budget"] = 4
        r.save(self.path, state)
        with self.assertRaises(r.AdapterError):
            r.load(self.path)

    def cumulative_plan(self, rates=None):
        self.path = self.path.with_name("cumulative.json")
        state = r.make_plan(self.path, {c: payload(c) for c in r.CLOUDS},
                            rates or {"COMMUNITY": 2.5, "SECURE": 3.0}, .2, budget=6, prior_spend=.15)
        self.arm()
        return state

    def test_explicit_cumulative_budget_accounts_prior_spend(self):
        state = self.cumulative_plan()
        self.assertEqual(state["schema"], 3)
        self.assertEqual(state["forecast"], 5.5 + .2 + .15)
        self.assertEqual(r.load(self.path)["prior_spend"], .15)
        self.assertEqual(r.summary(state)["budget_usd"], 6)
        self.assertEqual(r.summary(state)["prior_spend_usd"], .15)
        state["prior_spend"] = .01
        state["forecast"] = 5.5 + .2 + .01
        r.save(self.path, state)
        with self.assertRaises(r.AdapterError):
            r.load(self.path)

    def test_cumulative_limits_reject_nonfinite_and_overbudget_values(self):
        valid = dict(budget=6, rates={"COMMUNITY": 2.5, "SECURE": 3}, reserve=.2, prior_spend=.15)
        for changes in ({"prior_spend": -.01}, {"prior_spend": float("nan")},
                        {"prior_spend": float("inf")}, {"prior_spend": True},
                        {"budget": 6.01}, {"budget": 0}, {"budget": float("inf")},
                        {"budget": float("nan")}, {"prior_spend": .31},
                        {"rates": {"COMMUNITY": 0, "SECURE": 1}},
                        {"rates": {"COMMUNITY": -1, "SECURE": 1}},
                        {"rates": {"COMMUNITY": float("nan"), "SECURE": 1}},
                        {"rates": {"COMMUNITY": float("inf"), "SECURE": 1}},
                        {"rates": {"COMMUNITY": 5.8, "SECURE": .1}}):
            with self.subTest(changes=changes), self.assertRaises(r.AdapterError):
                r.validate_limits(**(valid | changes))
        with self.assertRaises(r.AdapterError):
            r.make_plan(self.path.with_name("implicit.json"), {c: payload(c) for c in r.CLOUDS},
                        valid["rates"], .2, budget=6)
        self.assertEqual(r.load(self.path)["schema"], 2)
        self.assertEqual(r.load(self.path)["budget"], 1.5)

    def test_cumulative_retry_contains_budget_preserves_clock_pending_safety(self):
        self.cumulative_plan({"COMMUNITY": 2, "SECURE": 2})
        self.reject_create()
        before = self.path.read_bytes()
        with self.assertRaises(r.AdapterError):
            r.create_once(self.path, "COMMUNITY", self.api, now=lambda: 1010,
                          retry_payload=payload("COMMUNITY"), retry_hourly=3.7)
        self.assertEqual(self.path.read_bytes(), before)
        self.api.create_error = r.ApiError(500)
        with self.assertRaises(r.ApiError):
            self.create("SECURE", 1010)
        self.api.create_error = None
        state = r.create_once(self.path, "COMMUNITY", self.api, now=lambda: 1020,
                              retry_payload=payload("COMMUNITY"), retry_hourly=3.5)
        self.assertEqual(state["forecast"], 5.5 + .2 + .15)
        self.assertEqual(state["prior_spend"], .15)
        self.assertEqual((state["t0"], state["deadline"]), (1000, 4600))
        self.assertEqual(len(self.api.rows), 2)
        for cloud in r.CLOUDS:
            with self.assertRaises(r.AdapterError):
                self.create(cloud, 1020)
            with self.assertRaises(r.AdapterError):
                r.create_once(self.path, cloud, self.api, now=lambda: 1020,
                              retry_payload=payload(cloud), retry_hourly=1)
        self.assertEqual(len(self.api.rows), 2)

    def test_cli_cumulative_plan_includes_prior_spend_and_pending_reserve(self):
        files = {}
        for cloud, gpu in (("COMMUNITY", "NVIDIA H100 NVL"), ("SECURE", "NVIDIA A100-SXM4-80GB")):
            files[cloud] = self.path.with_name(cloud + ".json")
            body = payload(cloud)
            body["gpu"]["id"] = gpu
            r.save(files[cloud], body)
        path = self.path.with_name("cli-cumulative.json")
        with contextlib.redirect_stdout(io.StringIO()):
            result = r.main(["plan", "--state", str(path), "--budget", "6", "--prior-spend", ".15",
                             "--extra-reserve", ".90", "--community-hourly", "2.60", "--secure-hourly", "1.60",
                             "--community-payload", str(files["COMMUNITY"]), "--secure-payload", str(files["SECURE"])])
        self.assertEqual(result, 0)
        state = r.load(path)
        self.assertEqual(state["schema"], 3)
        self.assertAlmostEqual(state["forecast"], 5.25)
        self.assertIsNone(state["t0"])
        self.assertEqual(state["extra_reserve"], .9)
        self.assertEqual(state["prior_spend"], .15)
        self.assertEqual(self.api.calls, [])

    def reject_create(self, cloud="COMMUNITY", now=1000):
        self.api.fail_status = 400
        try:
            with self.assertRaises(r.ApiError):
                self.create(cloud, now)
        finally:
            self.api.fail_status = None

    def test_explicit_placement_retry_preserves_clock_history_and_other_host(self):
        self.create("SECURE")
        self.reject_create()
        replacement = payload("COMMUNITY")
        replacement["gpu"]["id"] = "NVIDIA L40"
        replacement["dataCenterIds"] = ["test-dc"]
        state = r.create_once(self.path, "COMMUNITY", self.api, now=lambda: 1010,
                              retry_payload=replacement, retry_hourly=.4)
        entry = state["pods"]["COMMUNITY"]
        self.assertEqual(len(self.api.rows), 2)
        self.assertEqual(entry["payload"]["gpu"]["id"], "NVIDIA L40")
        self.assertEqual(entry["planned_payload"]["gpu"]["id"], r.GPU)
        self.assertEqual(entry["attempts"][0]["request"]["gpu"]["id"], r.GPU)
        self.assertEqual(entry["attempts"][0]["rate"], .34)
        self.assertEqual(entry["attempts"][1]["rate"], .4)
        self.assertEqual(state["forecast"], .4 + .74 + .2)
        self.assertEqual((state["t0"], state["deadline"]), (1000, 4600))
        with self.assertRaises(r.AdapterError):
            r.create_once(self.path, "COMMUNITY", self.api, now=lambda: 1010,
                          retry_payload=replacement, retry_hourly=.4)

    def test_placement_retry_cannot_change_fixed_fields_or_exceed_budget(self):
        self.reject_create()
        for mutate, rate in ((lambda p: p.update(disk=30), .34),
                             (lambda p: p["gpu"].update(minRamPerGpu=48), .34),
                             (lambda p: p.update(image="other@sha256:" + "b" * 64), .34),
                             (lambda p: None, 1.5)):
            replacement = payload("COMMUNITY")
            mutate(replacement)
            with self.assertRaises(r.AdapterError):
                r.create_once(self.path, "COMMUNITY", self.api, now=lambda: 1010,
                              retry_payload=replacement, retry_hourly=rate)
        self.assertEqual(len(r.load(self.path)["pods"]["COMMUNITY"]["attempts"]), 1)

    def test_successful_retry_clears_current_failure_and_preserves_rejection(self):
        problem = {"title": "No capacity", "detail": "no instances"}
        def reject(method, path, body=None):
            raise r.ApiError(400, problem)
        with self.assertRaises(r.ApiError):
            r.create_once(self.path, "COMMUNITY", reject, now=lambda: 1000)
        rejected = copy.deepcopy(r.load(self.path)["pods"]["COMMUNITY"]["attempts"][0])
        state = r.create_once(self.path, "COMMUNITY", self.api, now=lambda: 1010,
                              retry_payload=payload("COMMUNITY"), retry_hourly=.34)
        entry = state["pods"]["COMMUNITY"]
        self.assertEqual(entry["phase"], "TRACKED")
        self.assertNotIn("error_status", entry)
        self.assertNotIn("problem", entry)
        current = r.summary(state)["pods"]["COMMUNITY"]
        self.assertIsNone(current["error_status"])
        self.assertIsNone(current["problem"])
        self.assertEqual(entry["attempts"][0], rejected)
        self.assertEqual(rejected["error_status"], 400)
        self.assertEqual(rejected["problem"], problem)
        self.assertEqual(entry["attempts"][1]["response_status"], 201)
        persisted = r.load(self.path)["pods"]["COMMUNITY"]
        self.assertEqual(persisted, entry)

    def test_reconciled_allocation_clears_current_failure_preserves_history(self):
        self.api.create_error = r.ApiError(500, {"detail": "ambiguous creation"})
        with self.assertRaises(r.ApiError):
            self.create()
        state = r.load(self.path)
        history = copy.deepcopy(state["pods"]["COMMUNITY"]["attempts"])
        r.reconcile(state, self.api)
        entry = state["pods"]["COMMUNITY"]
        self.assertEqual(entry["phase"], "TRACKED")
        self.assertNotIn("error_status", entry)
        self.assertNotIn("problem", entry)
        self.assertEqual(entry["attempts"], history)
        self.assertEqual(history[0]["error_status"], 500)
        self.assertEqual(history[0]["problem"], {"detail": "ambiguous creation"})

    def test_placement_retry_ambiguous_and_matching_inventory_block(self):
        self.api.fail_status = 503
        with self.assertRaises(r.ApiError):
            self.create()
        self.api.fail_status = None
        with self.assertRaises(r.AdapterError):
            r.create_once(self.path, "COMMUNITY", self.api, now=lambda: 1010,
                          retry_payload=payload("COMMUNITY"), retry_hourly=.34)
        state = r.load(self.path)
        state["pods"]["COMMUNITY"].update(phase="REJECTED", error_status=400)
        r.save(self.path, state)
        row = self.api.pod(state["pods"]["COMMUNITY"]["payload"], "existing")
        self.api.rows["existing"] = row
        with self.assertRaises(r.AdapterError):
            r.create_once(self.path, "COMMUNITY", self.api, now=lambda: 1010,
                          retry_payload=payload("COMMUNITY"), retry_hourly=.34)
        self.assertEqual(len(state["pods"]["COMMUNITY"]["attempts"]), 1)

    def test_four_requests_max_and_original_window(self):
        self.reject_create()
        real_api = self.api
        def reject_post(method, path, body=None):
            if method == "POST":
                raise r.ApiError(400)
            return real_api(method, path, body)
        for tick in (1005, 1010, 1015):
            with self.assertRaises(r.ApiError):
                r.create_once(self.path, "COMMUNITY", reject_post, now=lambda: tick,
                              retry_payload=payload("COMMUNITY"), retry_hourly=.34)
        with self.assertRaises(r.AdapterError):
            r.create_once(self.path, "COMMUNITY", self.api, now=lambda: 1020,
                          retry_payload=payload("COMMUNITY"), retry_hourly=.34)
        state = r.load(self.path)
        self.assertEqual(len(state["pods"]["COMMUNITY"]["attempts"]), 4)
        self.assertEqual(state["t0"], 1000)
        self.reject_create("SECURE", 1020)
        self.arm(1300)
        with self.assertRaises(r.AdapterError):
            r.create_once(self.path, "SECURE", self.api, now=lambda: 1300,
                          retry_payload=payload("SECURE"), retry_hourly=.74)

    def test_retry_checks_all_inventory_pages_and_allows_pending_peer(self):
        self.reject_create()
        name = r.load(self.path)["pods"]["COMMUNITY"]["payload"]["name"]
        calls = []
        def pages(method, path, body=None):
            calls.append((method, path))
            self.assertEqual(method, "GET")
            if "cursor=" not in path:
                return 200, {"pods": [], "pagination": {"hasNextPage": True, "nextCursor": "next"}}
            return 200, {"pods": [{"id": "late", "name": name}], "pagination": {"hasNextPage": False}}
        with self.assertRaises(r.AdapterError):
            r.create_once(self.path, "COMMUNITY", pages, now=lambda: 1010,
                          retry_payload=payload("COMMUNITY"), retry_hourly=.34)
        self.assertEqual(len(calls), 2)
        state = r.load(self.path)
        self.api.create_error = r.ApiError(500)
        with self.assertRaises(r.ApiError):
            self.create("SECURE")
        self.api.create_error = None
        replacement = payload("COMMUNITY")
        replacement["gpu"]["minRamPerGpu"] = 52
        state = r.create_once(self.path, "COMMUNITY", self.api, now=lambda: 1010,
                             retry_payload=replacement, retry_hourly=.34)
        self.assertEqual(len(self.api.rows), 2)
        self.assertEqual(state["pods"]["SECURE"]["phase"], "PENDING")
        for cloud in r.CLOUDS:
            with self.assertRaises(r.AdapterError):
                r.create_once(self.path, cloud, self.api, now=lambda: 1010,
                              retry_payload=payload(cloud), retry_hourly=.34)
        self.assertEqual(len(self.api.rows), 2)
        self.assertEqual(r.cleanup_state(state, self.api), [])
        self.assertEqual(self.api.rows, {})

    def test_schema2_52gb_filter_and_legacy_64gb_floor(self):
        body = payload("COMMUNITY")
        body["gpu"]["minRamPerGpu"] = 52
        r.validate_payload(body, "COMMUNITY")
        body["gpu"]["minRamPerGpu"] = 48
        with self.assertRaises(r.AdapterError):
            r.validate_payload(body, "COMMUNITY")
        state = r.load(self.path)
        state["schema"] = 1
        entry = state["pods"]["COMMUNITY"]
        entry["payload"]["gpu"]["minRamPerGpu"] = 52
        entry["payload_sha256"] = r.digest(entry["payload"])
        r.save(self.path, state)
        with self.assertRaises(r.AdapterError):
            r.load(self.path)

    def test_history_payload_and_forecast_tampering_rejected(self):
        self.reject_create()
        original = r.load(self.path)
        for mutate in (lambda s: s.update(forecast=.01),
                       lambda s: s["pods"]["COMMUNITY"]["attempts"][0]["request"].update(disk=100),
                       lambda s: s["pods"]["COMMUNITY"]["planned_payload"].update(disk=100)):
            state = copy.deepcopy(original)
            mutate(state)
            r.save(self.path, state)
            with self.assertRaises(r.AdapterError):
                r.load(self.path)

    def test_legacy_rejects_generic_retry_without_changing_state(self):
        self.reject_create()
        state = r.load(self.path)
        state["schema"] = 1
        r.save(self.path, state)
        original = self.path.read_bytes()
        with self.assertRaises(r.AdapterError):
            r.create_once(self.path, "COMMUNITY", self.api, now=lambda: 1010,
                          retry_payload=payload("COMMUNITY"), retry_hourly=.34)
        self.assertEqual(self.path.read_bytes(), original)

    def test_create_intent_fsynced_before_post(self):
        original = self.api
        def check(method, path, body=None):
            if method == "POST":
                persisted = r.load(self.path)
                self.assertEqual(persisted["pods"]["COMMUNITY"]["phase"], "PENDING")
                self.assertEqual(persisted["deadline"], 4600)
            return original(method, path, body)
        state = r.create_once(self.path, "COMMUNITY", check, now=lambda: 1000)
        self.assertEqual(state["pods"]["COMMUNITY"]["id"], "pod1")

    def test_two_hosts_share_original_clock(self):
        self.create()
        self.arm(1010)
        state = self.create("SECURE", 1010)
        self.assertEqual(state["t0"], 1000)
        self.assertEqual(state["deadline"], 4600)
        self.assertEqual(len(self.api.rows), 2)
        with self.assertRaises(r.AdapterError):
            self.create("SECURE", 1010)

    def test_ambiguous_create_never_reposts_and_reconciles(self):
        self.api.create_error = r.ApiError()
        with self.assertRaises(r.ApiError):
            self.create()
        with self.assertRaises(r.AdapterError):
            self.create()
        state = r.load(self.path)
        r.reconcile(state, self.api)
        self.assertEqual(state["pods"]["COMMUNITY"]["id"], "pod1")
        self.assertEqual(sum(m == "POST" for m, _, _ in self.api.calls), 1)

    def test_first_other_cloud_create_with_pending_peer_is_bounded(self):
        self.api.create_error = r.ApiError(500)
        with self.assertRaises(r.ApiError):
            self.create("SECURE")
        self.api.create_error = None
        state = self.create("COMMUNITY", 1010)
        self.assertEqual(state["pods"]["SECURE"]["phase"], "PENDING")
        self.assertEqual(state["pods"]["COMMUNITY"]["phase"], "TRACKED")
        self.assertEqual(len(self.api.rows), 2)
        self.assertEqual(state["forecast"], 1.28)
        self.assertEqual((state["t0"], state["deadline"]), (1000, 4600))
        for cloud in r.CLOUDS:
            with self.assertRaises(r.AdapterError):
                self.create(cloud, 1010)
        self.assertEqual(sum(m == "POST" for m, _, _ in self.api.calls), 2)
        self.assertEqual(r.cleanup_state(state, self.api), [])
        self.assertEqual(self.api.rows, {})
        self.assertTrue(all(e["phase"] == "TERMINATED" for e in state["pods"].values()))

    def test_legacy_pending_peer_still_blocks_first_other_cloud_create(self):
        state = r.load(self.path)
        state["schema"] = 1
        r.save(self.path, state)
        self.api.create_error = r.ApiError(500)
        with self.assertRaises(r.ApiError):
            self.create("SECURE")
        self.api.create_error = None
        with self.assertRaises(r.AdapterError):
            self.create("COMMUNITY", 1010)
        self.assertEqual(sum(m == "POST" for m, _, _ in self.api.calls), 1)

    def test_empty_ambiguous_inventory_stays_pending(self):
        self.api.fail_status = 500
        with self.assertRaises(r.ApiError):
            self.create()
        self.api.fail_status = None
        state = r.load(self.path)
        r.reconcile(state, self.api)
        self.assertEqual(state["pods"]["COMMUNITY"]["phase"], "PENDING")
        self.assertTrue(r.cleanup_state(state, self.api))

    def test_guard_missing_or_unhealthy_blocks_create(self):
        for record in (None, {"pid": os.getpid(), "heartbeat": 1000, "healthy": False},
                       {"pid": os.getpid(), "heartbeat": 900, "healthy": True}):
            state = r.load(self.path)
            state["guard"] = record
            r.save(self.path, state)
            with self.assertRaises(r.AdapterError):
                self.create()
        self.assertEqual(self.api.calls, [])

    def test_late_and_clock_rollback_create_rejected(self):
        self.create()
        for now in (1400, 999):
            self.arm(now)
            with self.assertRaises(r.AdapterError):
                self.create("SECURE", now)
        self.assertEqual(len(self.api.rows), 1)

    def test_state_deadline_and_payload_mutation_rejected(self):
        self.create()
        state = r.load(self.path)
        state["deadline"] += 1
        r.save(self.path, state)
        with self.assertRaises(r.AdapterError):
            r.load(self.path)
        state["deadline"] -= 1
        state["pods"]["SECURE"]["payload"]["gpu"]["minRamPerGpu"] = 128
        r.save(self.path, state)
        with self.assertRaises(r.AdapterError):
            r.load(self.path)

    def test_wrong_id_and_duplicate_name_never_terminate(self):
        state = self.create()
        row = self.api.rows.pop("pod1")
        row["id"] = "other"
        self.api.rows["other"] = row
        self.assertTrue(r.cleanup_state(state, self.api))
        self.assertIn("other", self.api.rows)
        self.assertFalse(any(path.endswith("/action") for _, path, _ in self.api.calls))
        self.api.rows["pod1"] = {**row, "id": "pod1"}
        with self.assertRaises(r.AdapterError):
            r.reconcile(state, self.api)

    def test_terminate_204_followed_by_404_and_absence(self):
        state = self.create()
        self.assertEqual(r.cleanup_state(state, self.api), [])
        self.assertEqual(state["pods"]["COMMUNITY"]["phase"], "TERMINATED")
        self.assertEqual(self.api.rows, {})
        self.assertEqual(r.cleanup_state(state, self.api), [])

    def test_ambiguous_termination_reconciles_without_wrong_target(self):
        state = self.create()
        self.api.delete_ambiguous = True
        self.assertTrue(r.cleanup_state(state, self.api))
        self.assertEqual(r.cleanup_state(state, self.api), [])
        self.assertEqual(state["pods"]["COMMUNITY"]["phase"], "TERMINATED")

    def test_auth_and_ratelimit_never_confirm_cleanup(self):
        state = self.create()
        for code in (401, 429):
            self.api.fail_status = code
            self.assertTrue(r.cleanup_state(state, self.api))
            self.assertNotEqual(state["pods"]["COMMUNITY"]["phase"], "TERMINATED")

    def test_pagination_follows_cursor_even_empty_page(self):
        calls = []
        def pages(method, path):
            calls.append(path)
            if len(calls) == 1:
                return 200, {"pods": [], "pagination": {"hasNextPage": True, "nextCursor": "x/+"}}
            return 200, {"pods": [{"id": "p1"}], "pagination": {"hasNextPage": False, "nextCursor": None}}
        self.assertEqual(r.list_all_pods(pages), [{"id": "p1"}])
        self.assertIn("cursor=x%2F%2B", calls[1])

    def test_invalid_pagination_rejected(self):
        def repeat(*_):
            return 200, {"pods": [], "pagination": {"hasNextPage": True, "nextCursor": "x"}}
        with self.assertRaises(r.AdapterError):
            r.list_all_pods(repeat)

    def test_ssh_direct_only_and_validation(self):
        state = self.create()
        self.assertEqual(state["pods"]["COMMUNITY"]["ssh"]["port"], 2211)
        row = self.api.rows["pod1"]
        row["ssh"]["direct"] = None
        self.assertIsNone(r.ssh_endpoint(row))
        row["ssh"]["direct"] = {"host": "$(bad)", "port": 22, "username": "root"}
        with self.assertRaises(r.AdapterError):
            r.ssh_endpoint(row)

    def test_payload_rejects_credentials_network_volume_wrong_gpu_ram(self):
        for mutate in (lambda p: p["env"].update(RUNPOD_API_KEY="secret"),
                       lambda p: p["mounts"].update(network=[{"volumeId": "v"}]),
                       lambda p: p["gpu"].update(count=2),
                       lambda p: p["gpu"].update(minRamPerGpu=41)):
            body = payload("COMMUNITY")
            mutate(body)
            with self.assertRaises(r.AdapterError):
                r.validate_payload(body, "COMMUNITY")

    def test_guard_terminates_partial_at_original_cutoff(self):
        self.create()
        with contextlib.redirect_stdout(io.StringIO()):
            self.assertEqual(r.guard(self.path, self.api, now=lambda: 4360,
                                     monotonic=lambda: 0, sleep=lambda _: self.fail("must terminate")), 0)
        self.assertEqual(self.api.rows, {})

    def test_guard_monotonic_contains_wall_clock_rollback(self):
        self.create()
        walls = iter([4350, 4350, 1000])
        monos = iter([0, 0, 11])
        with contextlib.redirect_stdout(io.StringIO()):
            self.assertEqual(r.guard(self.path, self.api, now=lambda: next(walls),
                                     monotonic=lambda: next(monos), sleep=lambda _: None), 0)
        self.assertEqual(self.api.rows, {})

    def test_price_overrun_immediate_guard_cleanup(self):
        self.create()
        self.api.rows["pod1"]["cost"] = 1.60
        with contextlib.redirect_stdout(io.StringIO()):
            self.assertEqual(r.guard(self.path, self.api, now=lambda: 1010,
                                     monotonic=lambda: 0, sleep=lambda _: self.fail("must terminate")), 0)

    def test_guard_restart_after_clock_rollback_advances_durable_time(self):
        self.create()
        self.arm(4355)
        monos = iter([0, 0, 0, 6])
        with contextlib.redirect_stdout(io.StringIO()):
            self.assertEqual(r.guard(self.path, self.api, now=lambda: 1000,
                                     monotonic=lambda: next(monos), sleep=lambda _: None), 0)
        self.assertEqual(self.api.rows, {})

    def test_http_errors_and_cli_do_not_expose_secrets(self):
        secret = "SECRET_TOKEN_SENTINEL"
        with mock.patch.dict(os.environ, {"RUNPOD_API_KEY": secret}), \
             mock.patch.object(r.urllib.request, "urlopen", side_effect=urllib.error.HTTPError("url", 401, secret, {}, None)):
            with self.assertRaises(r.ApiError) as caught:
                r.api_call("GET", "/pods")
            self.assertNotIn(secret, str(caught.exception))
        with mock.patch.object(r, "create_once", side_effect=r.ApiError(401)), contextlib.redirect_stdout(io.StringIO()) as output:
            self.assertEqual(r.main(["create", "--state", str(self.path), "--cloud", "COMMUNITY"]), 1)
        self.assertNotIn(secret, output.getvalue())

    def test_explicit_ram_retry_only_after_definitive_400(self):
        state = r.load(self.path)
        entry = state["pods"]["COMMUNITY"]
        entry["payload"]["gpu"]["minRamPerGpu"] = 128
        entry["payload_sha256"] = r.hashlib.sha256(json.dumps(entry["payload"], sort_keys=True).encode()).hexdigest()
        r.save(self.path, state)
        self.api.fail_status = 400
        with self.assertRaises(r.ApiError):
            self.create()
        state = r.load(self.path)
        self.assertEqual(state["pods"]["COMMUNITY"]["phase"], "REJECTED")
        self.api.fail_status = None
        state = r.create_once(self.path, "COMMUNITY", self.api, now=lambda: 1010, retry_rejected_ram64=True)
        entry = state["pods"]["COMMUNITY"]
        self.assertEqual(entry["payload"]["gpu"]["minRamPerGpu"], 64)
        self.assertEqual(entry["attempts"][0]["request"]["gpu"]["minRamPerGpu"], 128)
        self.assertEqual(entry["attempts"][0]["error_status"], 400)
        self.assertEqual(len(entry["attempts"]), 2)
        self.assertEqual(state["t0"], 1000)
        with self.assertRaises(r.AdapterError):
            r.create_once(self.path, "COMMUNITY", self.api, now=lambda: 1010, retry_rejected_ram64=True)

    def test_ram_retry_cannot_bypass_ambiguous_failure(self):
        self.api.fail_status = 503
        with self.assertRaises(r.ApiError):
            self.create()
        self.api.fail_status = None
        with self.assertRaises(r.AdapterError):
            r.create_once(self.path, "COMMUNITY", self.api, now=lambda: 1000, retry_rejected_ram64=True)

    def test_problem_fields_are_bounded_and_redacted(self):
        with mock.patch.dict(os.environ, {"RUNPOD_API_KEY": "SECRET"}):
            result = r.safe_problem(json.dumps({"detail": "capacity SECRET Bearer another-secret token=third-secret",
                                                "title": "No capacity", "unrelated": "hidden"}))
        self.assertEqual(set(result), {"detail", "title"})
        self.assertNotIn("SECRET", result["detail"])
        self.assertNotIn("another-secret", result["detail"])
        self.assertNotIn("third-secret", result["detail"])

    def test_initial_api_errors_never_arm_or_allow_create(self):
        for status in (403, 502):
            self.api.fail_status = status
            with contextlib.redirect_stdout(io.StringIO()) as output, self.assertRaises(InterruptedError):
                r.guard(self.path, self.api, now=lambda: 1000, monotonic=lambda: 0,
                        sleep=lambda _: (_ for _ in ()).throw(InterruptedError()))
            record = r.load(self.path)["guard"]
            self.assertFalse(record["healthy"])
            self.assertTrue(record["errors"])
            self.assertNotIn('"event": "ARMED"', output.getvalue())
            with self.assertRaises(r.AdapterError):
                self.create()
        self.assertFalse(any(method == "POST" for method, _, _ in self.api.calls))

    def test_resumed_success_arms_after_initial_failure(self):
        self.api.fail_status = 502
        ticks = [1000]
        def advance(_):
            if ticks[0] == 1000:
                self.api.fail_status = None
                ticks[0] = 1005
            else:
                raise InterruptedError()
        with contextlib.redirect_stdout(io.StringIO()) as output, self.assertRaises(InterruptedError):
            r.guard(self.path, self.api, now=lambda: ticks[0], monotonic=lambda: 0, sleep=advance)
        record = r.load(self.path)["guard"]
        self.assertEqual(record["last_success"], 1005)
        self.assertEqual(record["errors"], [])
        self.assertTrue(record["healthy"])
        self.assertEqual(output.getvalue().count('"event": "ARMED"'), 1)
        self.create(now=1005)

    def test_last_good_inventory_does_not_override_new_error(self):
        self.api.fail_status = 403
        with contextlib.redirect_stdout(io.StringIO()), self.assertRaises(InterruptedError):
            r.guard(self.path, self.api, now=lambda: 1005, monotonic=lambda: 0,
                    sleep=lambda _: (_ for _ in ()).throw(InterruptedError()))
        record = r.load(self.path)["guard"]
        self.assertEqual(record["last_success"], 1000)
        self.assertEqual(record["heartbeat"], 1005)
        with self.assertRaises(r.AdapterError):
            self.create(now=1005)
        record.update(healthy=True, errors=[], heartbeat=1100)
        with self.assertRaises(r.AdapterError):
            r.guard_live({"guard": record}, 1100)

    def test_unhealthy_guard_still_attempts_due_cleanup(self):
        self.create()
        self.api.fail_status = 403
        with contextlib.redirect_stdout(io.StringIO()), self.assertRaises(InterruptedError):
            r.guard(self.path, self.api, now=lambda: 4360, monotonic=lambda: 0,
                    sleep=lambda _: (_ for _ in ()).throw(InterruptedError()))
        self.assertIn(("GET", "/pods/pod1", None), self.api.calls)
        self.assertFalse(r.load(self.path)["guard"]["healthy"])

    def test_http_request_has_truthful_user_agent(self):
        response = mock.MagicMock()
        response.__enter__.return_value = response
        response.status = 200
        response.read.return_value = b"{}"
        with mock.patch.dict(os.environ, {"RUNPOD_API_KEY": "test"}), \
             mock.patch.object(r.urllib.request, "urlopen", return_value=response) as opener:
            r.api_call("GET", "/pods")
        request = opener.call_args.args[0]
        self.assertEqual(request.get_header("User-agent"), "gaussian-moat-runpod/1")


if __name__ == "__main__":
    unittest.main()
