package lab.gate_test

import rego.v1

# --- shared fixtures ---

build_id_ok := {
	"kind": "build-identity", "verified": true, "signer": "ci",
	"predicate": {"signatureVerified": true, "tree": "abc123", "actor": "alice"},
}

unit_test_ok := {
	"kind": "unit-test", "verified": true, "signer": "ci",
	"predicate": {"failed": 0, "passed": 10},
}

scan_ok := {
	"kind": "security-scan", "verified": true, "signer": "ci",
	"predicate": {"critical": 0, "high": 0},
}

# --- allow ---

test_allow_dev if {
	data.lab.gate.allow with input as {
		"stage": "DEV", "expected_tree": "abc123",
		"evidence": [build_id_ok, unit_test_ok],
	}
}

test_allow_staging if {
	data.lab.gate.allow with input as {
		"stage": "STAGING", "expected_tree": "abc123",
		"evidence": [build_id_ok, unit_test_ok, scan_ok],
	}
}

# --- deny: rule 1 (no build-identity) ---

test_deny_no_build_identity if {
	data.lab.gate.deny["no verified build-identity evidence"] with input as {
		"stage": "DEV", "expected_tree": "abc123",
		"evidence": [unit_test_ok],
	}
}

# --- deny: rule 2 (signature not verified) ---

test_deny_signature_not_verified if {
	data.lab.gate.deny["build-identity: signatureVerified is false"] with input as {
		"stage": "DEV", "expected_tree": "abc123",
		"evidence": [
			{"kind": "build-identity", "verified": true, "signer": "ci",
				"predicate": {"signatureVerified": false, "tree": "abc123"}},
			unit_test_ok,
		],
	}
}

# --- deny: rule 3 (tree mismatch) ---

test_deny_tree_mismatch if {
	data.lab.gate.deny["build-identity: tree does not match expected_tree"] with input as {
		"stage": "DEV", "expected_tree": "abc123",
		"evidence": [
			{"kind": "build-identity", "verified": true, "signer": "ci",
				"predicate": {"signatureVerified": true, "tree": "different"}},
			unit_test_ok,
		],
	}
}

# --- deny: rule 4 (no unit-test) ---

test_deny_no_unit_test if {
	data.lab.gate.deny["no verified unit-test evidence"] with input as {
		"stage": "DEV", "expected_tree": "abc123",
		"evidence": [build_id_ok],
	}
}

# --- deny: rule 4 (failed tests) ---

test_deny_failed_tests if {
	data.lab.gate.deny["unit-test: failed > 0"] with input as {
		"stage": "DEV", "expected_tree": "abc123",
		"evidence": [
			build_id_ok,
			{"kind": "unit-test", "verified": true, "signer": "ci",
				"predicate": {"failed": 2, "passed": 8}},
		],
	}
}

# --- deny: rule 5 (no security-scan, STAGING only) ---

test_deny_no_scan_staging if {
	data.lab.gate.deny["no verified security-scan evidence"] with input as {
		"stage": "STAGING", "expected_tree": "abc123",
		"evidence": [build_id_ok, unit_test_ok],
	}
}

test_no_scan_rule_on_dev if {
	not data.lab.gate.deny["no verified security-scan evidence"] with input as {
		"stage": "DEV", "expected_tree": "abc123",
		"evidence": [build_id_ok, unit_test_ok],
	}
}

# --- deny: rule 5 (critical findings) ---

test_deny_critical if {
	data.lab.gate.deny["security-scan: critical > 0"] with input as {
		"stage": "STAGING", "expected_tree": "abc123",
		"evidence": [
			build_id_ok, unit_test_ok,
			{"kind": "security-scan", "verified": true, "signer": "ci",
				"predicate": {"critical": 1, "high": 0}},
		],
	}
}

# --- deny: rule 5 (high findings) ---

test_deny_high if {
	data.lab.gate.deny["security-scan: high > 0"] with input as {
		"stage": "STAGING", "expected_tree": "abc123",
		"evidence": [
			build_id_ok, unit_test_ok,
			{"kind": "security-scan", "verified": true, "signer": "ci",
				"predicate": {"critical": 0, "high": 3}},
		],
	}
}

# --- PROD fixtures ---

approval_independent := {
	"kind": "release-approval", "verified": true, "signer": "ci",
	"predicate": {"approver": "bob", "ticket": "CHG-001", "tree": "abc123"},
}

approval_self := {
	"kind": "release-approval", "verified": true, "signer": "ci",
	"predicate": {"approver": "alice", "ticket": "CHG-001", "tree": "abc123"},
}

prod_base_evidence := [build_id_ok, unit_test_ok, scan_ok]

# --- allow: PROD ---

test_allow_prod if {
	data.lab.gate.allow with input as {
		"stage": "PROD", "expected_tree": "abc123",
		"evidence": array.concat(prod_base_evidence, [approval_independent]),
	}
}

# self-approval does not block when an independent one is also present
test_allow_prod_self_plus_independent if {
	data.lab.gate.allow with input as {
		"stage": "PROD", "expected_tree": "abc123",
		"evidence": array.concat(prod_base_evidence, [approval_self, approval_independent]),
	}
}

# --- deny: rule 6 (no approval) ---

test_deny_prod_no_approval if {
	data.lab.gate.deny["no release-approval evidence"] with input as {
		"stage": "PROD", "expected_tree": "abc123",
		"evidence": prod_base_evidence,
	}
}

# --- deny: rule 6 (self-approval only) ---

test_deny_prod_self_approval_only if {
	data.lab.gate.deny["no independent release-approval (self-approval does not count)"] with input as {
		"stage": "PROD", "expected_tree": "abc123",
		"evidence": array.concat(prod_base_evidence, [approval_self]),
	}
}

# self-approval does NOT deny when an independent one is also present
test_self_approval_does_not_block_independent if {
	not data.lab.gate.deny["no independent release-approval (self-approval does not count)"] with input as {
		"stage": "PROD", "expected_tree": "abc123",
		"evidence": array.concat(prod_base_evidence, [approval_self, approval_independent]),
	}
}
