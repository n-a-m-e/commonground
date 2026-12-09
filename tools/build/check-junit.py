"""Validate standard Gradle JUnit reports; new tests require no packaging edits.

Require existing suites, named security/migration cases and no failed/skipped tests.
Gradle 8.x can report success when no tests are discovered.
"""
from pathlib import Path
import sys
import xml.etree.ElementTree as ET

directory, *required = sys.argv[1:]
suites = {}
for report in sorted(Path(directory).glob("TEST-*.xml")):
    suite = ET.parse(report).getroot()
    cases = suite.findall("testcase")
    assert cases and int(suite.attrib["tests"]) == len(cases), report
    assert all(int(suite.attrib.get(k, 0)) == 0 for k in ("errors", "failures", "skipped")), report
    suites[suite.attrib["name"]] = {case.attrib["name"].split("(")[0] for case in cases}
assert suites, directory
for requirement in required:
    name, _, method = requirement.partition("#")
    assert name in suites, requirement
    assert not method or method in suites[name], requirement
print(f"{sum(map(len, suites.values()))} tests passed across {len(suites)} suites")
