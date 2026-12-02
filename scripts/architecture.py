#!/usr/bin/env python3
"""Check the production Swift dependency matrices in a freshly built native index store."""
import argparse
import ctypes as c
import json
import subprocess
from collections import defaultdict
from pathlib import Path


# Keep the functional requirements in the order of the original design audit.
CORE_DOMAINS = (
    "Process Support Tabs", "Git Storage SmartDiff SpeculativeGit", "Providers Presentation",
    "Agents Review AgentControl", "Actions ExternalTools ControlPlane Teleport Setup Terminal",
)
UI_DOMAINS = (
    "Shared Avatars ProviderViews HistoryGraph", "Preferences AppIdentity UIRuntime", "Model", "Terminal",
    "Repository Changes CommitDetail Sheets Bisect Blame Cleanup HistoryTools Patches Reflog Signing SmartDiff "
    "SpeculativeGit Stacks Stashes Storage SubmodulesLFS PullRequestReview AgentControl ControlPlane "
    "Actions CustomActions ExternalTools", "Tabs Workspaces", "Agents MenuBar Notifications Teleport Monitoring",
    "Settings Setup Palette Windows About", "App Updates",
)
SCOPES = ("GitaCore", "GitaCore/Git", "GitaCore/Providers", "GitaUI", "GitaUI/Repository")


class IndexString(c.Structure):
    _fields_ = [("data", c.c_void_p), ("length", c.c_size_t)]

    def text(self):
        return c.string_at(self.data, self.length).decode()


class SwiftIndex:
    """Read each main source file's own record through libIndexStore's C API."""

    def __init__(self, path):
        compiler = subprocess.check_output(["xcrun", "--find", "swiftc"], text=True).strip()
        library = c.CDLL(str(Path(compiler).parents[1] / "lib/libIndexStore.dylib"))
        pointer = c.c_void_p
        self.callback = c.CFUNCTYPE(c.c_bool, pointer, pointer)

        def bind(name, result, *arguments):
            function = getattr(library, "indexstore_" + name)
            function.restype, function.argtypes = result, arguments
            return function

        self.store = bind("store_create", pointer, c.c_char_p, pointer)(bytes(path), None)
        if not self.store:
            raise ValueError(f"Cannot open index store at {path}")
        self.units = path / "v5/units"
        self.unit = bind("unit_reader_create", pointer, pointer, c.c_char_p, pointer)
        self.main_file = bind("unit_reader_get_main_file", IndexString, pointer)
        self.module_name = bind("unit_reader_get_module_name", IndexString, pointer)
        self.dependencies = bind("unit_reader_dependencies_apply_f", c.c_bool, pointer, pointer, self.callback)
        self.dep_path = bind("unit_dependency_get_filepath", IndexString, pointer)
        self.dep_name = bind("unit_dependency_get_name", IndexString, pointer)
        self.close_unit = bind("unit_reader_dispose", None, pointer)
        self.record = bind("record_reader_create", pointer, pointer, c.c_char_p, pointer)
        self.occurrences = bind("record_reader_occurrences_apply_f", c.c_bool, pointer, pointer, self.callback)
        self.symbol = bind("occurrence_get_symbol", pointer, pointer)
        self.usr = bind("symbol_get_usr", IndexString, pointer)
        self.kind = bind("symbol_get_kind", c.c_uint, pointer)
        self.roles = bind("occurrence_get_roles", c.c_uint64, pointer)
        self.close_record = bind("record_reader_dispose", None, pointer)

    def source_records(self, sources):
        records = {}
        # An incremental build can retain obsolete units after moving a file between targets.
        for unit in sorted(self.units.glob("*.o-*"), key=lambda path: path.stat().st_mtime_ns):
            reader = self.unit(self.store, unit.name.encode(), None)
            if not reader:
                raise ValueError(f"Cannot read compiler unit {unit.name}")
            path = Path(self.main_file(reader).text())
            if path in sources:
                module = self.module_name(reader).text()

                @self.callback
                def collect(_, dependency):
                    if self.dep_path(dependency).text() == str(path):
                        name = self.dep_name(dependency).text()
                        if name:
                            records[sources[path]] = (module, name)
                    return True

                self.dependencies(reader, None, collect)
            self.close_unit(reader)
        missing = set(sources.values()) - records.keys()
        if missing:
            raise ValueError("Missing compiler records: " + ", ".join(sorted(missing)))
        return records

    def references(self, records):
        definitions, references = defaultdict(set), defaultdict(set)
        for path, (_, name) in records.items():
            reader = self.record(self.store, name.encode(), None)
            if not reader:
                raise ValueError(f"Cannot read compiler record for {path}")

            @self.callback
            def collect(_, occurrence):
                symbol = self.symbol(occurrence)
                usr = self.usr(symbol).text()
                roles = self.roles(occurrence)
                if usr:
                    # An extension (kind 9) adds members without redeclaring the extended type.
                    if roles & 3 and self.kind(symbol) != 9:
                        definitions[usr].add(path)
                    if roles & 4:
                        references[path].add(usr)
                return True

            self.occurrences(reader, None, collect)
            self.close_record(reader)
        return {p: {q for usr in references[p] for q in definitions.get(usr, ())} for p in records}


def components(graph):
    """Tarjan components in dependency-first order for consumer-to-provider edges."""
    indices, low, stack, active, result = {}, {}, [], set(), []

    def visit(node):
        indices[node] = low[node] = len(indices)
        stack.append(node)
        active.add(node)
        for other in sorted(graph[node]):
            if other not in indices:
                visit(other)
                low[node] = min(low[node], low[other])
            elif other in active:
                low[node] = min(low[node], indices[other])
        if indices[node] == low[node]:
            component = []
            while True:
                member = stack.pop()
                active.remove(member)
                component.append(member)
                if member == node:
                    break
            result.append(sorted(component))

    for node in sorted(graph):
        if node not in indices:
            visit(node)
    return result


def provider_dependencies(graph):
    """Report a path if a hosted provider depends on another hosted provider."""
    peers = {"GitHub", "Vercel", "Orca"}
    violations = []
    for source in sorted(peers):
        visited = {source}
        pending = [(source,)]
        while pending:
            path = pending.pop()
            for node in sorted(graph[path[-1]] - visited):
                visited.add(node)
                route = (*path, node)
                if node in peers:
                    violations.append(route)
                pending.append(route)
    return violations


def group_files(records):
    domains = {("GitaCore", name): f"FR{i}" for i, group in enumerate(CORE_DOMAINS, 1) for name in group.split()}
    domains.update({("GitaUI", name): f"FR{i}" for i, group in enumerate(UI_DOMAINS, 6) for name in group.split()})
    groups = defaultdict(dict)
    for path, (module, _) in records.items():
        target, *parts = path.split("/")
        groups["Targets"][path] = module
        if target in ("GitaApp", "GitaAgentHelper"):
            domain = "FR14" if target == "GitaApp" else "FR4"
        else:
            domain = domains[target, parts[0]]
        groups["Functional domains"][path] = domain
        for scope in SCOPES:
            prefix = scope + "/"
            if path.startswith(prefix):
                child, separator, _ = path[len(prefix):].partition("/")
                groups[scope][path] = child if separator else "(root)"
    return groups


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("index_store", type=Path)
    parser.add_argument("--json", action="store_true", help="print the adjacency lists and component order")
    args = parser.parse_args()
    root = Path("Sources").resolve()
    sources = {p: p.relative_to(root).as_posix() for p in root.rglob("*.swift")}
    index = SwiftIndex(args.index_store)
    records = index.source_records(sources)
    edges = index.references(records)
    matrices = {}
    failed = False
    for scope, groups in group_files(records).items():
        graph = {name: set() for name in groups.values()}
        for p, name in groups.items():
            graph[name].update(groups[q] for q in edges[p] if q in groups and groups[q] != name)
        order = components(graph)
        cycles = [component for component in order if len(component) > 1]
        peer_paths = provider_dependencies(graph) if scope == "GitaCore/Providers" else []
        failed |= bool(cycles or peer_paths)
        matrices[scope] = {"edges": {n: sorted(v) for n, v in graph.items()}, "components": order}
        if peer_paths:
            matrices[scope]["provider_dependencies"] = peer_paths
        if not args.json:
            for path in peer_paths:
                print("Provider dependency: " + " -> ".join(path))
            print(f"{scope}: {len(graph)} nodes, {sum(map(len, graph.values()))} edges, cycles {cycles}")
    if args.json:
        print(json.dumps({"files": len(records), "matrices": matrices}, sort_keys=True))
    else:
        print(f"Checked {len(records)} production Swift files.")
    return int(failed)


if __name__ == "__main__":
    raise SystemExit(main())
