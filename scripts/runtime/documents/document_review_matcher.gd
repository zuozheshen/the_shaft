class_name DocumentReviewMatcher
extends RefCounted

const ExcerptBuilder := preload("res://scripts/dialogue/call_excerpt_builder.gd")


static func context_matches(state: DispatchDocumentState, constraints: Array) -> bool:
	for item: Dictionary in constraints:
		if not _matches(state, state.get_current_field(state.session_id, item.ref), item):
			return false
	return true


static func challenge_matches(rule: DocumentReviewRule, state: DispatchDocumentState,
		a: Dictionary, b: Dictionary) -> bool:
	if rule.requirement_key != &"" or not context_matches(state, rule.context):
		return false
	for pair: Dictionary in rule.pairs:
		if ((_matches(state, a, pair.a) and _matches(state, b, pair.b)) \
				or (_matches(state, a, pair.b) and _matches(state, b, pair.a))) \
				and context_matches(state, pair.get("context", [])):
			return true
	return false


static func review_answered(state: DispatchDocumentState, question_id: StringName) -> bool:
	return state != null and state.passenger_events.get(
		"review/" + String(question_id), {}).get("status") in ["resolved", "presented"]


static func path_matches(rule: DocumentReviewRule, state: DispatchDocumentState) -> bool:
	for id: StringName in rule.requires_answered:
		if not review_answered(state, id):
			return false
	for id: StringName in rule.excludes_answered:
		if review_answered(state, id):
			return false
	return true


static func _matches(state: DispatchDocumentState, field: Dictionary, constraint: Dictionary) -> bool:
	if field.is_empty() or not field.has_value or field.acquisition.route != constraint.route \
			or field.acquisition.document_source.kind != constraint.source_kind:
		return false
	if constraint.has("excerpt_title"):
		return _matches_excerpt(state, field, constraint)
	return field.ref == constraint.ref and typeof(field.comparable_value) == typeof(constraint.value) \
		and field.comparable_value == constraint.value


static func _matches_excerpt(state: DispatchDocumentState, field: Dictionary, constraint: Dictionary) -> bool:
	if field.ref.field_id != constraint.field_id:
		return false
	# 标题限定本单真实呈现的事件。仍逐项核对实际取得的版本、字段及原始出处。
	for event: Dictionary in state.passenger_events.values():
		if event.title != constraint.excerpt_title \
				or field.ref.document_id != ExcerptBuilder.document_id(event.source_event_id):
			continue
		var document := ExcerptBuilder.build(event, state.session_id, event.passenger_id, event.resource_path)
		if document == null or document.version != field.ref.version:
			return false
		var snapshot := document.snapshot()
		var original: Dictionary = snapshot.fields.get(constraint.field_id, {})
		return not original.is_empty() and field.source == original.source \
			and field.acquisition.document_source == snapshot.source \
			and field.comparable_value == original.comparable_value
	return false


static func valid(rule: DocumentReviewRule) -> bool:
	if rule == null or String(rule.question_id).strip_edges().is_empty() or rule.response_title.strip_edges().is_empty():
		return false
	if rule.requirement_key != &"":
		if rule.applicability_key == &"" or not rule.pairs.is_empty() \
				or rule.supplement_action.is_empty() or rule.supplement_refs.is_empty():
			return false
	elif rule.pairs.is_empty() or rule.applicability_key != &"":
		return false
	if rule.supplement_action.is_empty() != rule.supplement_refs.is_empty():
		return false
	if not _valid_context(rule.context):
		return false
	for pair: Dictionary in rule.pairs:
		if not _valid_constraint(pair.get("a")) or not _valid_constraint(pair.get("b")) \
				or not _valid_context(pair.get("context", [])):
			return false
		if pair.a.has("ref") and pair.b.has("ref") and pair.a.ref.document_id == pair.b.ref.document_id:
			return false
	var supplement_ids := {}
	for ref: Dictionary in rule.supplement_refs:
		if not DispatchDocumentState.valid_ref(ref) or supplement_ids.has(String(ref.document_id)):
			return false
		supplement_ids[String(ref.document_id)] = true
	return true


static func _valid_context(value: Variant) -> bool:
	if not value is Array:
		return false
	for constraint: Variant in value:
		if not _valid_constraint(constraint) or not constraint.has("ref"):
			return false
	return true


static func _valid_constraint(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	if value.has("excerpt_title"):
		return value.excerpt_title is String and not value.excerpt_title.strip_edges().is_empty() \
			and value.get("field_id") is String and not value.field_id.is_empty() \
			and value.get("route") == "main" and value.get("source_kind") == "call_excerpt"
	if not value.get("ref") is Dictionary:
		return false
	var kinds: Array = DispatchDocumentState.ROUTES.get(value.get("route", ""), [])
	return DispatchDocumentState.valid_ref(value.ref, true) and value.get("source_kind") in kinds \
		and value.has("value") and typeof(value.value) in [TYPE_STRING, TYPE_BOOL, TYPE_INT, TYPE_FLOAT]
