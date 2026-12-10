package lab.gate

import rego.v1

default allow := false

allow if count(deny) == 0

ev(kind) := [e |
	some e in input.evidence
	e.kind == kind
	e.verified == true
]

# Rule 1 - no verified build-identity
deny contains "no verified build-identity evidence" if {
	count(ev("build-identity")) == 0
}

# Rule 2 - commit signature not verified
deny contains "build-identity: signatureVerified is false" if {
	some e in ev("build-identity")
	e.predicate.signatureVerified == false
}

# Rule 3 - content tree mismatch
deny contains "build-identity: tree does not match expected_tree" if {
	some e in ev("build-identity")
	e.predicate.tree != input.expected_tree
}

# Rule 4 - no verified unit-test evidence
deny contains "no verified unit-test evidence" if {
	count(ev("unit-test")) == 0
}

# Rule 4 - failed tests
deny contains "unit-test: failed > 0" if {
	some e in ev("unit-test")
	e.predicate.failed > 0
}

# Rule 5 (STAGING) - no security-scan evidence
deny contains "no verified security-scan evidence" if {
	input.stage == "STAGING"
	count(ev("security-scan")) == 0
}

# Rule 5 (STAGING) - critical findings
deny contains "security-scan: critical > 0" if {
	input.stage == "STAGING"
	some e in ev("security-scan")
	e.predicate.critical > 0
}

# Rule 5 (STAGING) - high findings
deny contains "security-scan: high > 0" if {
	input.stage == "STAGING"
	some e in ev("security-scan")
	e.predicate.high > 0
}
