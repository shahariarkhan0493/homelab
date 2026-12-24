"""Offline tests: environment quoting, template isolation and role wiring."""

import importlib.util
import json
from pathlib import Path
import unittest

import jinja2
import yaml


ANSIBLE = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location(
    "compose_env", ANSIBLE / "filter_plugins/compose_env.py"
)
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)

SERVICE_KEYS = {
    "media-arr": {
        "MEDIA_BIND_IP", "MEDIA_MOUNT", "PUID", "PGID", "VPN_COUNTRIES",
        "WIREGUARD_PRIVATE_KEY", "NZBGET_USER", "NZBGET_PASS",
    },
    "immich": {
        "UPLOAD_LOCATION", "DB_DATA_LOCATION", "TZ", "IMMICH_VERSION",
        "DB_PASSWORD", "DB_USERNAME", "DB_DATABASE_NAME",
    },
    "grafana": {
        "GRAFANA_SMTP_HOST", "GRAFANA_SMTP_USER", "GRAFANA_SMTP_FROM_ADDRESS",
        "GRAFANA_SMTP_FROM_NAME", "GRAFANA_SERVER_ROOT_URL", "GRAFANA_ALERT_EMAIL",
    },
    "jellyfin": {"MEDIA_BIND_IP", "MEDIA_MOUNT", "PUID", "PGID"},
}


def decode_rendered(text):
    # Renderer emits JSON double-quoted strings with Compose's additional
    # literal-dollar escape. Decode those without executing shell expressions.
    return {
        key: json.loads(value.replace("\\$", "$"))
        for line in text.splitlines()
        if line and not line.startswith("#")
        for key, value in [line.split("=", 1)]
    }


class EnvironmentTests(unittest.TestCase):
    def test_special_characters_survive_quoting(self):
        for value in [
            "", "plain", "white space # literal", "a'b\"c", "secret$HOME",
            "${DO_NOT_EXPAND}", "trailing\\", "\\$literal", "line\nnext",
            "tabs\tand\rcarriage", "caf\u00e9",
        ]:
            with self.subTest(value=value):
                self.assertEqual(
                    decode_rendered("VALUE=" + module.compose_env(value))["VALUE"],
                    value,
                )

    def test_nul_is_rejected(self):
        with self.assertRaises(ValueError):
            module.compose_env("bad\x00value")

    def test_templates_only_export_their_service_settings(self):
        all_keys = set().union(*SERVICE_KEYS.values())
        values = {key: f"synthetic {key} $literal # ' \\" for key in all_keys}
        values.update({
            "ANSIBLE_BECOME_PASSWORD": "controller-only",
            "TAILSCALE_OAUTH_CLIENT_SECRET": "controller-only",
            "QBITTORRENT_USER": "controller-only",
            "QBITTORRENT_PASS": "controller-only",
            "GRAFANA_SMTP_PASSWORD": "separate-file-secret",
        })
        environment = jinja2.Environment(undefined=jinja2.StrictUndefined)
        environment.filters["compose_env"] = module.compose_env

        def lookup(plugin, key, **kwargs):
            self.assertEqual(plugin, "ansible.builtin.env")
            return values[key]

        environment.globals.update(lookup=lookup, undef=lambda: None)
        for role, keys in SERVICE_KEYS.items():
            with self.subTest(role=role):
                path = ANSIBLE / "roles" / role / "templates/env.j2"
                rendered = environment.from_string(path.read_text()).render()
                self.assertEqual(decode_rendered(rendered), {k: values[k] for k in keys})

    def test_private_template_tasks_have_restricted_permissions(self):
        for role in SERVICE_KEYS:
            tasks = yaml.safe_load((ANSIBLE / "roles" / role / "tasks/main.yml").read_text())
            task = next(t for t in tasks if t.get("ansible.builtin.template", {}).get("src") == "env.j2")
            args = task["ansible.builtin.template"]
            with self.subTest(role=role):
                self.assertEqual(args["owner"], "root")
                self.assertEqual(args["group"], "root")
                self.assertEqual(args["mode"], "0600")
                self.assertTrue(task["no_log"])
                self.assertFalse(task["diff"])


if __name__ == "__main__":
    unittest.main()
