import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from architecture import components, provider_dependencies


class DependencyTests(unittest.TestCase):
    def test_components_distinguish_cycle_from_consumer_and_dependency(self):
        graph = {"app": {"a"}, "a": {"b"}, "b": {"a", "base"}, "base": set()}
        self.assertEqual(components(graph), [["base"], ["a", "b"], ["app"]])

    def test_provider_independence_includes_indirect_dependencies(self):
        graph = {"GitHub": {"Contracts"}, "Vercel": {"Contracts"}, "Orca": set(), "Contracts": set()}
        self.assertEqual(provider_dependencies(graph), [])
        graph["Contracts"].add("Orca")
        self.assertEqual(provider_dependencies(graph), [
            ("GitHub", "Contracts", "Orca"), ("Vercel", "Contracts", "Orca"),
        ])
